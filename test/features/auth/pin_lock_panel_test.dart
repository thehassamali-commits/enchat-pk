import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/app_lock_service.dart';
import 'package:enchat_pk/features/auth/pin_lock_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppLockService> _lock(
  WidgetTester tester, {
  String? panic,
  Future<void> Function()? onPanic,
}) async {
  final lock = AppLockService(
    secrets: MemoryKeyStore(),
    onPanic: onPanic,
    iterations: 1,
  );
  await tester.runAsync(() => lock.configure(pin: '1234', panicPin: panic));
  return lock;
}

Future<void> _type(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    await tester.tap(find.byKey(ValueKey('pin-key-$digit')));
    await tester.pump();
  }
  // The check runs real async work (hashing).
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pump();
}

Future<void> _show(
  WidgetTester tester,
  AppLockService lock,
  VoidCallback onUnlocked,
) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.blue,
        body: PinLockPanel(lock: lock, onUnlocked: onUnlocked),
      ),
    ),
  );
}

/// Like testWidgets, but removes the panel at the end so no timer stays pending.
void panelTest(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
  });
}

void main() {
  panelTest('the right PIN unlocks', (tester) async {
    final lock = await _lock(tester);
    var unlocked = 0;
    await _show(tester, lock, () => unlocked++);
    await _type(tester, '1234');
    expect(unlocked, 1);
  });

  panelTest('a wrong PIN shows the tries left', (tester) async {
    final lock = await _lock(tester);
    var unlocked = 0;
    await _show(tester, lock, () => unlocked++);
    await _type(tester, '0000');
    expect(unlocked, 0);
    expect(find.textContaining('2 tries left'), findsOneWidget);
    await _type(tester, '0000');
    expect(find.textContaining('1 try left'), findsOneWidget);
  });

  panelTest('three wrong PINs start a wait and the keys stop working',
      (tester) async {
    final lock = await _lock(tester);
    var unlocked = 0;
    await _show(tester, lock, () => unlocked++);
    await _type(tester, '0000');
    await _type(tester, '0000');
    await _type(tester, '0000');
    expect(find.textContaining('Wait 30 s'), findsOneWidget);

    // Even the right PIN is ignored while waiting.
    await _type(tester, '1234');
    expect(unlocked, 0);

    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Wait 29 s'), findsOneWidget);

  });

  panelTest('the panic PIN looks exactly like a normal unlock',
      (tester) async {
    var wiped = 0;
    final lock = await _lock(tester, panic: '4321', onPanic: () async => wiped++);
    var unlocked = 0;
    await _show(tester, lock, () => unlocked++);
    await _type(tester, '4321');
    expect(unlocked, 1);
    expect(wiped, 1);
    expect(find.textContaining('Wrong'), findsNothing);
  });

  panelTest('backspace removes the last digit', (tester) async {
    final lock = await _lock(tester);
    var unlocked = 0;
    await _show(tester, lock, () => unlocked++);
    await tester.tap(find.byKey(const ValueKey('pin-key-1')));
    await tester.tap(find.byKey(const ValueKey('pin-key-9')));
    await tester.tap(find.byKey(const ValueKey('pin-key-backspace')));
    await tester.pump();
    for (final d in ['2', '3', '4']) {
      await tester.tap(find.byKey(ValueKey('pin-key-$d')));
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(unlocked, 1);
  });
}
