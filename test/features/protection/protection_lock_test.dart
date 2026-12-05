import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/app_lock_service.dart';
import 'package:enchat_pk/features/protection/protection_center_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app(ProtectionSettings settings, AppLockService lock) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProtectionSettings>.value(value: settings),
      ChangeNotifierProvider<AppLockService?>.value(value: lock),
    ],
    child: const MaterialApp(home: ProtectionCenterScreen()),
  );
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Finder get _lockSwitch => find.widgetWithText(SwitchListTile, 'App lock with panic PIN');

void main() {
  testWidgets('turning the lock On without a PIN opens the PIN setup',
      (tester) async {
    _tall(tester);
    final settings = ProtectionSettings();
    settings.setSwitch(ProtectionSwitch.appLock, false);
    final lock = AppLockService(secrets: MemoryKeyStore(), iterations: 1);
    await tester.pumpWidget(_app(settings, lock));

    await tester.tap(_lockSwitch);
    await tester.pumpAndSettle();
    expect(find.text('Choose a 4 digit PIN'), findsOneWidget);
  });

  testWidgets('leaving the PIN setup puts the switch back to Off',
      (tester) async {
    _tall(tester);
    final settings = ProtectionSettings();
    settings.setSwitch(ProtectionSwitch.appLock, false);
    final lock = AppLockService(secrets: MemoryKeyStore(), iterations: 1);
    await tester.pumpWidget(_app(settings, lock));

    await tester.tap(_lockSwitch);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pin-setup-close')));
    await tester.pumpAndSettle();
    expect(settings.isOn(ProtectionSwitch.appLock), isFalse);
  });

  testWidgets('choosing Maximum without a PIN asks for one', (tester) async {
    _tall(tester);
    final settings = ProtectionSettings();
    final lock = AppLockService(secrets: MemoryKeyStore(), iterations: 1);
    await tester.pumpWidget(_app(settings, lock));

    await tester.tap(find.text('Maximum'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a 4 digit PIN'), findsOneWidget);
  });

  testWidgets('turning the lock Off asks for the current PIN', (tester) async {
    _tall(tester);
    final settings = ProtectionSettings();
    settings.setSwitch(ProtectionSwitch.appLock, true);
    final lock = AppLockService(secrets: MemoryKeyStore(), iterations: 1);
    await tester.runAsync(() => lock.configure(pin: '1111'));
    await tester.pumpWidget(_app(settings, lock));

    await tester.tap(_lockSwitch);
    await tester.pumpAndSettle();
    expect(find.text('Enter your current PIN'), findsOneWidget);
    // Still On until the PIN is right.
    expect(settings.isOn(ProtectionSwitch.appLock), isTrue);

    for (final d in ['1', '1', '1', '1']) {
      await tester.tap(find.byKey(ValueKey('pin-key-$d')));
      await tester.pump();
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(settings.isOn(ProtectionSwitch.appLock), isFalse);
  });

  testWidgets('"Change PIN" shows only after a PIN exists', (tester) async {
    _tall(tester);
    final settings = ProtectionSettings();
    final lock = AppLockService(secrets: MemoryKeyStore(), iterations: 1);
    await tester.pumpWidget(_app(settings, lock));
    expect(find.byKey(const ValueKey('change-pin')), findsNothing);

    await tester.runAsync(() => lock.configure(pin: '1111'));
    await tester.pump();
    expect(find.byKey(const ValueKey('change-pin')), findsOneWidget);
  });
}
