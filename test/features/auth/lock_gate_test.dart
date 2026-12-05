import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/app_lock_service.dart';
import 'package:enchat_pk/features/auth/lock_gate.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Clock {
  DateTime now = DateTime(2026, 12, 3, 10);
  DateTime call() => now;
}

/// Goes through the same steps Android does when the app leaves the screen.
Future<void> _leave(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
    await tester.pump();
  }
}

Future<void> _back(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
    await tester.pump();
  }
}

Future<({AppLockService lock, ProtectionSettings settings, _Clock clock})>
    _app(WidgetTester tester, {bool appLock = true, bool hideIdle = false}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final lock = AppLockService(secrets: MemoryKeyStore(), iterations: 1);
  await tester.runAsync(() => lock.configure(pin: '1234'));
  final settings = ProtectionSettings();
  settings.applyPreset(ProtectionPreset.everyday);
  settings.setSwitch(ProtectionSwitch.appLock, appLock);
  settings.setSwitch(ProtectionSwitch.hideChatsWhenIdle, hideIdle);
  final clock = _Clock();

  await tester.pumpWidget(
    MaterialApp(
      home: const Scaffold(body: Text('inside the app')),
      builder: (context, child) => LockGate(
        lock: lock,
        settings: settings,
        clock: clock.call,
        child: child!,
      ),
    ),
  );
  return (lock: lock, settings: settings, clock: clock);
}

/// Like testWidgets, but removes the app at the end so no timer stays pending.
void gateTest(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
  });
}

void main() {
  gateTest('coming back after a long time asks for the PIN', (tester) async {
    final app = await _app(tester);
    expect(find.byKey(const ValueKey('lock-overlay')), findsNothing);

    await _leave(tester);
    app.clock.now = app.clock.now.add(const Duration(minutes: 2));
    await _back(tester);
    expect(find.byKey(const ValueKey('lock-overlay')), findsOneWidget);

    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.byKey(ValueKey('pin-key-$d')));
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.byKey(const ValueKey('lock-overlay')), findsNothing);
    expect(find.text('inside the app'), findsOneWidget);
  });

  gateTest('a very short visit away does not lock', (tester) async {
    final app = await _app(tester);
    await _leave(tester);
    app.clock.now = app.clock.now.add(const Duration(seconds: 3));
    await _back(tester);
    expect(find.byKey(const ValueKey('lock-overlay')), findsNothing);
  });

  gateTest('with the app lock switch Off nothing locks', (tester) async {
    final app = await _app(tester, appLock: false);
    await _leave(tester);
    app.clock.now = app.clock.now.add(const Duration(minutes: 5));
    await _back(tester);
    expect(find.byKey(const ValueKey('lock-overlay')), findsNothing);
  });

  gateTest('the app is covered while it is in the background',
      (tester) async {
    await _app(tester);
    await _leave(tester);
    expect(find.byKey(const ValueKey('privacy-cover')), findsOneWidget);
    await _back(tester);
    expect(find.byKey(const ValueKey('privacy-cover')), findsNothing);
  });

  gateTest('hide when idle blurs after 10 s and a long press shows it',
      (tester) async {
    await _app(tester, appLock: false, hideIdle: true);
    expect(find.byKey(const ValueKey('idle-cover')), findsNothing);

    await tester.pump(const Duration(seconds: 11));
    expect(find.byKey(const ValueKey('idle-cover')), findsOneWidget);

    await tester.longPress(find.byKey(const ValueKey('idle-cover')));
    await tester.pump();
    expect(find.byKey(const ValueKey('idle-cover')), findsNothing);
  });

  gateTest('a touch restarts the idle timer', (tester) async {
    await _app(tester, appLock: false, hideIdle: true);
    await tester.pump(const Duration(seconds: 8));
    await tester.tap(find.text('inside the app'));
    await tester.pump(const Duration(seconds: 8));
    expect(find.byKey(const ValueKey('idle-cover')), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const ValueKey('idle-cover')), findsOneWidget);
  });
}
