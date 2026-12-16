import 'package:enchat_pk/core/auth/auth_repository.dart';
import 'package:enchat_pk/core/auth/mock_auth_repository.dart';
import 'package:enchat_pk/features/auth/auth_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app() {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const AuthScreen()),
      GoRoute(path: '/chats', builder: (context, state) => const Text('CHATS')),
    ],
  );
  return Provider<AuthRepository>.value(
    value: MockAuthRepository(delay: Duration.zero),
    child: MaterialApp.router(routerConfig: router),
  );
}

Future<void> _fill(
  WidgetTester tester,
  String handle, {
  String email = 'user@example.com',
}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), email);
  await tester.enterText(fields.at(1), 'password123');
  await tester.enterText(fields.at(2), handle);
}

Future<void> _tapCreate(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Create account'));
  await tester.tap(find.text('Create account'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty form shows validation messages', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _tapCreate(tester);

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Use at least 10 characters'), findsOneWidget);
    expect(find.text('Choose a handle'), findsOneWidget);
  });

  testWidgets('a taken handle shows an error and stays on the screen',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _fill(tester, 'hassam');
    await _tapCreate(tester);

    expect(find.text('That handle is taken. Try another.'), findsOneWidget);
    expect(find.text('CHATS'), findsNothing);
  });

  testWidgets('a free handle signs up and opens the chats screen',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _fill(tester, 'brand_new_user');
    await _tapCreate(tester);

    expect(find.text('CHATS'), findsOneWidget);
  });

  testWidgets('an email that already has an account is refused',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _fill(tester, 'brand_new_user', email: 'taken@example.com');
    await _tapCreate(tester);

    expect(
      find.text('This email already has an account. Log in instead.'),
      findsOneWidget,
    );
    expect(find.text('CHATS'), findsNothing);
  });
}
