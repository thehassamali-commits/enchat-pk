import 'package:enchat_pk/core/auth/auth_repository.dart';
import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:enchat_pk/features/auth/after_sign_in.dart';
import 'package:enchat_pk/features/auth/auth_screen.dart';
import 'package:enchat_pk/features/auth/choose_handle_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app(MockAuthRepository repo, {String start = '/'}) {
  final router = GoRouter(
    initialLocation: start,
    routes: [
      GoRoute(path: '/', builder: (context, state) => const AuthScreen()),
      GoRoute(path: '/chats', builder: (context, state) => const Text('CHATS')),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const Text('WELCOME'),
      ),
      GoRoute(
        path: '/choose-handle',
        builder: (context, state) => const ChooseHandleScreen(),
      ),
    ],
  );
  return Provider<AuthRepository>.value(
    value: repo,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  test('a Google sign in needs a handle until one is chosen', () async {
    final repo = MockAuthRepository(delay: Duration.zero);
    await repo.signInWithGoogle();
    expect(repo.isSignedIn, isTrue);
    expect(await repo.needsHandle(), isTrue);
    expect(await routeAfterSignIn(repo), '/choose-handle');

    await repo.chooseHandle('Gina_Real');
    expect(repo.handle, 'gina_real');
    expect(await repo.needsHandle(), isFalse);
    expect(await routeAfterSignIn(repo), '/chats');
  });

  test('a taken handle is refused and a normal log in goes to the chats',
      () async {
    final repo = MockAuthRepository(delay: Duration.zero);
    await repo.signInWithGoogle();
    expect(
      () => repo.chooseHandle('hassam'),
      throwsA(isA<AuthFailure>()),
    );
    final other = MockAuthRepository(delay: Duration.zero);
    await other.logIn(email: 'a@b.com', password: 'password123');
    expect(await routeAfterSignIn(other), '/chats');
  });

  test('nobody signed in goes to Welcome', () async {
    final repo = MockAuthRepository(delay: Duration.zero);
    expect(await routeAfterSignIn(repo), '/welcome');
  });

  testWidgets('Continue with Google leads to the choose handle screen',
      (tester) async {
    await tester.pumpWidget(_app(MockAuthRepository(delay: Duration.zero)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your handle'), findsOneWidget);
  });

  testWidgets('choose handle: taken shows an error, a free one opens chats',
      (tester) async {
    final repo = MockAuthRepository(delay: Duration.zero);
    // The mock waits on a real timer: run it outside the fake clock.
    await tester.runAsync(repo.signInWithGoogle);
    await tester.pumpWidget(_app(repo, start: '/choose-handle'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'hassam');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('That handle is taken. Try another.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'gina_real');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('CHATS'), findsOneWidget);
    expect(repo.handle, 'gina_real');
  });

  testWidgets('choose handle: Log out goes back to Welcome', (tester) async {
    final repo = MockAuthRepository(delay: Duration.zero);
    // The mock waits on a real timer: run it outside the fake clock.
    await tester.runAsync(repo.signInWithGoogle);
    await tester.pumpWidget(_app(repo, start: '/choose-handle'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('choose-handle-logout')));
    await tester.pumpAndSettle();
    expect(find.text('WELCOME'), findsOneWidget);
    expect(repo.isSignedIn, isFalse);
  });
}
