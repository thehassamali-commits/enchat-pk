import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/chat/mock_chat_repository.dart';
import 'package:enchat_pk/core/social/mock_social_repository.dart';
import 'package:enchat_pk/core/social/social_repository.dart';
import 'package:enchat_pk/features/conversations/conversations_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app({required bool meetOnly}) {
  final settings = ProtectionSettings(startOff: true);
  if (meetOnly) settings.setSwitch(ProtectionSwitch.meetToConnectOnly, true);
  return MultiProvider(
    providers: [
      Provider<ChatRepository>.value(
        value: MockChatRepository(delay: Duration.zero),
      ),
      Provider<SocialRepository>.value(
        value: MockSocialRepository(delay: Duration.zero),
      ),
      ChangeNotifierProvider<ProtectionSettings>.value(value: settings),
    ],
    child: const MaterialApp(home: ConversationsScreen()),
  );
}

void main() {
  testWidgets('the bell shows how many requests wait for me', (tester) async {
    await tester.pumpWidget(_app(meetOnly: false));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('requests-button')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('requests-button')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with "Meet to connect only" On there is no bell',
      (tester) async {
    await tester.pumpWidget(_app(meetOnly: true));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('requests-button')), findsNothing);
  });
}
