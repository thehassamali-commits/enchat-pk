import 'dart:typed_data';

import 'package:enchat_pk/core/account/account_repository.dart';
import 'package:enchat_pk/core/account/mock_account_repository.dart';
import 'package:enchat_pk/core/social/mock_social_repository.dart';
import 'package:enchat_pk/core/social/social_repository.dart';
import 'package:enchat_pk/features/profile/profile_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakePicker implements PhotoPicker {
  @override
  Future<Uint8List?> pick() async => Uint8List.fromList([1, 2, 3]);
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Widget _app({
  required MockAccountRepository account,
  required MockSocialRepository social,
}) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const ProfileScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const Text('welcome page')),
    ],
  );
  return MultiProvider(
    providers: [
      Provider<AccountRepository>.value(value: account),
      Provider<SocialRepository>.value(value: social),
      Provider<PhotoPicker>.value(value: _FakePicker()),
      ChangeNotifierProvider<ProtectionSettings>.value(
        value: ProtectionSettings(startOff: true),
      ),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('choosing a picture uploads it and offers Remove', (tester) async {
    _tall(tester);
    final account = MockAccountRepository(delay: Duration.zero);
    await tester.pumpWidget(
      _app(
        account: account,
        social: MockSocialRepository(delay: Duration.zero),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('remove-photo')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('change-photo')));
    await tester.pumpAndSettle();
    expect(account.hasAvatar, isTrue);
    expect(find.byKey(const ValueKey('remove-photo')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('remove-photo')));
    await tester.pumpAndSettle();
    expect(account.hasAvatar, isFalse);
    expect(find.byKey(const ValueKey('remove-photo')), findsNothing);
  });

  testWidgets('"Let people find me" is saved', (tester) async {
    _tall(tester);
    final social = MockSocialRepository(delay: Duration.zero);
    await tester.pumpWidget(
      _app(
        account: MockAccountRepository(delay: Duration.zero),
        social: social,
      ),
    );
    await tester.pumpAndSettle();
    expect(await social.discoverable(), isTrue);

    await tester.tap(find.byKey(const ValueKey('discoverable-switch')));
    await tester.pumpAndSettle();
    expect(await social.discoverable(), isFalse);
  });

  testWidgets('delete account needs DELETE typed, then erases and leaves',
      (tester) async {
    _tall(tester);
    final account = MockAccountRepository(delay: Duration.zero);
    await tester.pumpWidget(
      _app(
        account: account,
        social: MockSocialRepository(delay: Duration.zero),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete my account'));
    await tester.pumpAndSettle();

    // Disabled until the word is typed.
    TextButton confirm() => tester.widget<TextButton>(
          find.byKey(const ValueKey('delete-confirm')),
        );
    expect(confirm().onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('delete-confirm-field')),
      'DELETE',
    );
    await tester.pump();
    expect(confirm().onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('delete-confirm')));
    await tester.pumpAndSettle();
    expect(account.deleted, isTrue);
    expect(find.text('welcome page'), findsOneWidget);
  });

  testWidgets('cancelling the delete dialog keeps the account', (tester) async {
    _tall(tester);
    final account = MockAccountRepository(delay: Duration.zero);
    await tester.pumpWidget(
      _app(
        account: account,
        social: MockSocialRepository(delay: Duration.zero),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete my account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(account.deleted, isFalse);
  });
}
