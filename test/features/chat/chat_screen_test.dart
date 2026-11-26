import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/chat/mock_chat_repository.dart';
import 'package:enchat_pk/core/models/conversation.dart';
import 'package:enchat_pk/features/chat/chat_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

final Conversation _ayesha = Conversation(
  id: 'c1',
  handle: 'ayesha',
  lastMessage: 'x',
  lastActivity: DateTime(2026, 11, 25, 12),
);

Widget _app(Widget screen, {ChatRepository? repo}) {
  return MultiProvider(
    providers: [
      Provider<ChatRepository>.value(
        value: repo ?? MockChatRepository(delay: Duration.zero),
      ),
      ChangeNotifierProvider<ProtectionSettings>(
        create: (_) => ProtectionSettings(),
      ),
    ],
    child: MaterialApp(home: screen),
  );
}

void main() {
  testWidgets('shows the messages and keeps a sealed one locked', (tester) async {
    await tester.pumpWidget(_app(ChatScreen(conversation: _ayesha)));
    await tester.pumpAndSettle();

    expect(find.text('@ayesha'), findsOneWidget);
    expect(find.text('Salam! Did you reach home?'), findsOneWidget);
    // The sealed message hides its text and shows a lock instead.
    expect(find.text('Sealed message'), findsOneWidget);
    expect(find.text('Happy birthday! (opens later)'), findsNothing);
  });

  testWidgets('the send button is off while the box is empty', (tester) async {
    await tester.pumpWidget(_app(ChatScreen(conversation: _ayesha)));
    await tester.pumpAndSettle();

    final send = tester.widget<IconButton>(
      find.byKey(const ValueKey('send-button')),
    );
    expect(send.onPressed, isNull);
  });

  testWidgets('sending a message shows it and clears the box', (tester) async {
    await tester.pumpWidget(_app(ChatScreen(conversation: _ayesha)));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('message-field')),
      'see you soon',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('send-button')));
    await tester.pumpAndSettle();

    expect(find.text('see you soon'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('message-field')),
    );
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('a chat that does not exist shows a friendly message', (tester) async {
    await tester.pumpWidget(_app(const ChatScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Chat not found'), findsOneWidget);
  });
}
