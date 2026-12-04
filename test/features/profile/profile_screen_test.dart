import 'package:enchat_pk/core/auth/auth_repository.dart';
import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:enchat_pk/core/crypto/key_store.dart';
import 'package:enchat_pk/core/lock/panic_wiper.dart';
import 'package:enchat_pk/core/lock/unlock_log.dart';
import 'package:enchat_pk/core/storage/key_value_store.dart';
import 'package:enchat_pk/features/profile/profile_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Widget _app({
  required AuthRepository auth,
  UnlockLog? log,
  PanicWiper? wiper,
  ProtectionSettings? settings,
}) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/welcome', builder: (_, __) => const Text('welcome page')),
      GoRoute(path: '/auth', builder: (_, __) => const Text('auth page')),
    ],
  );
  return MultiProvider(
    providers: [
      Provider<AuthRepository>.value(value: auth),
      ChangeNotifierProvider<UnlockLog?>.value(value: log),
      Provider<PanicWiper?>.value(value: wiper),
      ChangeNotifierProvider<ProtectionSettings>.value(
        value: settings ?? ProtectionSettings(),
      ),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('shows the real handle and email', (tester) async {
    _tall(tester);
    final auth = MockAuthRepository(delay: Duration.zero);
    // The mock waits with a real timer, so run it outside the fake clock.
    await tester.runAsync(
      () => auth.signUp(email: 'ali@example.com', password: 'x', handle: 'Ali'),
    );
    await tester.pumpWidget(_app(auth: auth));
    await tester.pumpAndSettle();
    expect(find.text('@ali'), findsOneWidget);
    expect(find.text('ali@example.com'), findsOneWidget);
  });

  testWidgets('shows the real unlock log', (tester) async {
    _tall(tester);
    final log = UnlockLog(
      MemoryKeyValueStore(),
      clock: () => DateTime(2026, 12, 3, 21, 5),
    );
    await log.record(success: true);
    await log.record(success: false);
    final settings = ProtectionSettings();
    settings.setSwitch(ProtectionSwitch.unlockLog, true);
    await tester.pumpWidget(
      _app(
        auth: MockAuthRepository(delay: Duration.zero),
        log: log,
        settings: settings,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Wrong PIN'), findsOneWidget);
    expect(find.text('Correct PIN'), findsOneWidget);
    expect(find.text('3 Dec, 21:05'), findsNWidgets(2));
  });

  testWidgets('says so when the log switch is Off', (tester) async {
    _tall(tester);
    final settings = ProtectionSettings();
    settings.setSwitch(ProtectionSwitch.unlockLog, false);
    await tester.pumpWidget(
      _app(
        auth: MockAuthRepository(delay: Duration.zero),
        log: UnlockLog(MemoryKeyValueStore()),
        settings: settings,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('The log is off'), findsOneWidget);
  });

  testWidgets('"Erase all chats" wipes the keys and goes to Welcome',
      (tester) async {
    _tall(tester);
    final secrets = MemoryKeyStore();
    await secrets.write('identity_seed_u1', [1, 2, 3]);
    var signedOut = 0;
    final wiper = PanicWiper(
      secrets: secrets,
      store: MemoryKeyValueStore(),
      signOut: () async => signedOut++,
    );
    await tester.pumpWidget(
      _app(auth: MockAuthRepository(delay: Duration.zero), wiper: wiper),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Erase all chats on this phone'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Erase all chats on this phone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erase'));
    await tester.pumpAndSettle();

    expect(await secrets.read('identity_seed_u1'), isNull);
    expect(signedOut, 1);
    expect(find.text('welcome page'), findsOneWidget);
  });
}
