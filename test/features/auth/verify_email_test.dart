import 'package:enchat_pk/core/auth/auth_repository.dart';
import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:enchat_pk/features/auth/auth_screen.dart';
import 'package:enchat_pk/features/auth/verify_email_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app() {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const AuthScreen()),
      GoRoute(
        path: '/verify',
        builder: (context, state) => VerifyEmailScreen(
          email: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(path: '/chats', builder: (context, state) => const Text('CHATS')),
    ],
  );
  return Provider<AuthRepository>.value(
    value: MockAuthRepository(delay: Duration.zero, requireEmailCode: true),
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('sign up asks for the emailed code, a wrong code is refused',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'user@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await tester.enterText(fields.at(2), 'brand_new_user');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Check your email'), findsOneWidget);
    expect(find.textContaining('user@example.com'), findsOneWidget);
    expect(find.byKey(const Key('spam-hint')), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '000000');
    await tester.ensureVisible(find.text('Verify'));
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(
      find.text('That code is wrong or expired. Try again.'),
      findsOneWidget,
    );
    expect(find.text('CHATS'), findsNothing);
  });

  testWidgets('the right code finishes sign up and opens the chats',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'user@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await tester.enterText(fields.at(2), 'brand_new_user');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.ensureVisible(find.text('Verify'));
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.text('CHATS'), findsOneWidget);
  });

  testWidgets('a code that is not numbers is rejected before sending',
      (tester) async {
    await tester.pumpWidget(
      Provider<AuthRepository>.value(
        value: MockAuthRepository(delay: Duration.zero),
        child: const MaterialApp(home: VerifyEmailScreen(email: 'a@b.co')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'abcdef');
    await tester.ensureVisible(find.text('Verify'));
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.text('The code is only numbers'), findsOneWidget);
  });
}
