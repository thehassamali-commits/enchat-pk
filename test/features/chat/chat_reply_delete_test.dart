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

Widget _app() {
  return MultiProvider(
    providers: [
      Provider<ChatRepository>.value(
        value: MockChatRepository(delay: Duration.zero),
      ),
      ChangeNotifierProvider<ProtectionSettings>(
        create: (_) => ProtectionSettings(),
      ),
    ],
    child: MaterialApp(home: ChatScreen(conversation: _ayesha)),
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.pumpWidget(_app());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('reply: pick a message, answer it, the quote shows',
      (tester) async {
    await _open(tester);

    await tester.longPress(find.byKey(const ValueKey('bubble-m-a')));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('select-reply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reply-strip')), findsOneWidget);
    expect(find.text('Replying to @ayesha'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('message-field')),
      'Yes, I am home',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('send-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('reply-quote')), findsOneWidget);
    expect(find.text('Yes, I am home'), findsOneWidget);
    expect(find.byKey(const ValueKey('reply-strip')), findsNothing);
  });

  testWidgets('a reply can be cancelled', (tester) async {
    await _open(tester);
    await tester.longPress(find.byKey(const ValueKey('bubble-m-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('select-reply')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reply-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reply-strip')), findsNothing);
  });

  testWidgets('delete for me removes a friend\'s message, no "everyone" choice',
      (tester) async {
    await _open(tester);
    expect(find.text('Salam! Did you reach home?'), findsOneWidget);

    await tester.longPress(find.byKey(const ValueKey('bubble-m-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('select-delete')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('delete-for-everyone')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('delete-for-me')));
    await tester.pumpAndSettle();
    expect(find.text('Salam! Did you reach home?'), findsNothing);
    expect(find.text('1 selected'), findsNothing);
  });

  testWidgets('delete for everyone leaves a note on my own message',
      (tester) async {
    await _open(tester);
    await tester.longPress(find.byKey(const ValueKey('bubble-m-b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('select-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete-for-everyone')));
    await tester.pumpAndSettle();

    expect(find.text('You deleted this message'), findsOneWidget);
    expect(
      find.text('Yes, just now. I will send the file tonight.'),
      findsNothing,
    );
  });

  testWidgets('select all, then delete for me, empties the chat',
      (tester) async {
    await _open(tester);
    await tester.longPress(find.byKey(const ValueKey('bubble-m-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('select-all')));
    await tester.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('select-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete-for-me')));
    await tester.pumpAndSettle();
    expect(find.text('Say hello'), findsOneWidget);
  });

  testWidgets('clear chat asks once and empties the chat', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('chat-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-clear')));
    await tester.pumpAndSettle();
    expect(find.text('Say hello'), findsOneWidget);
  });

  testWidgets('cancel leaves select mode', (tester) async {
    await _open(tester);
    await tester.longPress(find.byKey(const ValueKey('bubble-m-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('select-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsNothing);
  });

  testWidgets('the emoji panel types an emoji into the box', (tester) async {
    await _open(tester);
    expect(find.byKey(const ValueKey('emoji-panel')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('emoji-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('emoji-panel')), findsOneWidget);

    await tester.tap(find.text('😀').first);
    await tester.pump();
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('message-field')),
    );
    expect(field.controller!.text, '😀');

    await tester.tap(find.byKey(const ValueKey('emoji-backspace')));
    await tester.pump();
    expect(field.controller!.text, isEmpty);
  });
}
