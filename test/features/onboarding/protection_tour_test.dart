import 'package:enchat_pk/app/app_prefs.dart';
import 'package:enchat_pk/core/auth/auth_repository.dart';
import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:enchat_pk/features/onboarding/protection_tour_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app(AppPrefs prefs, ProtectionSettings settings) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const ProtectionTourScreen(),
      ),
      GoRoute(path: '/welcome', builder: (context, state) => const Text('WELCOME')),
      GoRoute(path: '/chats', builder: (context, state) => const Text('CHATS')),
    ],
  );
  return MultiProvider(
    providers: [
      Provider<AuthRepository>.value(
        value: MockAuthRepository(delay: Duration.zero),
      ),
      ChangeNotifierProvider<AppPrefs>.value(value: prefs),
      ChangeNotifierProvider<ProtectionSettings>.value(value: settings),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Skip ends the guide at once and remembers it', (tester) async {
    _tall(tester);
    final prefs = AppPrefs();
    await tester.pumpWidget(_app(prefs, ProtectionSettings(startOff: true)));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Enchat'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tour-skip')));
    await tester.pumpAndSettle();

    expect(prefs.tourDone, isTrue);
    expect(find.text('WELCOME'), findsOneWidget);
  });

  testWidgets('each page explains a protection and can turn it on',
      (tester) async {
    _tall(tester);
    final settings = ProtectionSettings(startOff: true);
    await tester.pumpWidget(_app(AppPrefs(), settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Meet to connect only'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tour-switch-meetToConnectOnly')));
    await tester.pumpAndSettle();
    expect(settings.isOn(ProtectionSwitch.meetToConnectOnly), isTrue);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Block screenshots'), findsOneWidget);
    expect(settings.isOn(ProtectionSwitch.blockScreenshots), isFalse);
  });

  testWidgets('the last page starts the app', (tester) async {
    _tall(tester);
    final prefs = AppPrefs();
    await tester.pumpWidget(_app(prefs, ProtectionSettings(startOff: true)));
    await tester.pumpAndSettle();

    for (var i = 0; i < 7; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('You are ready'), findsOneWidget);
    await tester.tap(find.text('Start using Enchat'));
    await tester.pumpAndSettle();

    expect(prefs.tourDone, isTrue);
    expect(find.text('WELCOME'), findsOneWidget);
  });
}
