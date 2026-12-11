import 'package:enchat_pk/app/app_prefs.dart';
import 'package:enchat_pk/app/router.dart';
import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/app_lock_service.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:enchat_pk/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('without an app lock the splash moves straight on', (
    tester,
  ) async {
    appRouter.go('/');
    await tester.pumpWidget(
      EnchatApp(authRepository: MockAuthRepository(delay: Duration.zero)),
    );
    // The splash logo floats continuously; wait for routing to complete.
    await tester.pump(const Duration(seconds: 1));
    // Not signed in: Welcome.
    expect(find.byKey(const ValueKey('pin-key-1')), findsNothing);
  });

  testWidgets('with the app lock On the splash asks for the PIN', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    appRouter.go('/');

    final lock = AppLockService(secrets: MemoryKeyStore(), iterations: 1);
    await tester.runAsync(() => lock.configure(pin: '1234'));
    final settings = ProtectionSettings();
    settings.setSwitch(ProtectionSwitch.appLock, true);

    await tester.pumpWidget(
      EnchatApp(
        authRepository: MockAuthRepository(delay: Duration.zero),
        protectionSettings: settings,
        appLock: lock,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('pin-key-1')), findsOneWidget);
    expect(find.textContaining('1234'), findsNothing);
  });

  testWidgets('the first time the app opens it shows the guide with Skip', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    appRouter.go('/');

    final prefs = AppPrefs();
    await tester.pumpWidget(
      EnchatApp(
        authRepository: MockAuthRepository(delay: Duration.zero),
        prefs: prefs,
      ),
    );
    await _pumpUntilFound(tester, find.text('Welcome to Enchat'));
    expect(find.text('Welcome to Enchat'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tour-skip')));
    await _pumpUntilFound(tester, find.text('Chat that follows your rules.'));
    expect(prefs.tourDone, isTrue);
    expect(find.text('Chat that follows your rules.'), findsOneWidget);
  });
}
