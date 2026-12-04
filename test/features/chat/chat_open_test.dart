import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/chat/mock_chat_repository.dart';
import 'package:enchat_pk/core/models/chat_message.dart';
import 'package:enchat_pk/core/models/conversation.dart';
import 'package:enchat_pk/core/models/message_rules.dart';
import 'package:enchat_pk/features/chat/chat_screen.dart';
import 'package:enchat_pk/features/chat/message_bubble.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

final Conversation _sara = Conversation(
  id: 'c3',
  handle: 'sara.k',
  lastMessage: 'x',
  lastActivity: DateTime(2026, 11, 29, 12),
);

Widget _screen(ChatRepository repo, Conversation chat) {
  return MultiProvider(
    providers: [
      Provider<ChatRepository>.value(value: repo),
      ChangeNotifierProvider<ProtectionSettings>(
        create: (_) => ProtectionSettings(),
      ),
    ],
    child: MaterialApp(home: ChatScreen(conversation: chat)),
  );
}

/// A repository that fails like the real one when the friend's key changed.
class _KeyChangedRepo extends MockChatRepository {
  _KeyChangedRepo() : super(delay: Duration.zero);

  @override
  Future<List<ChatMessage>> messages(String conversationId) =>
      throw const KeyChangedFailure();
}

void main() {
  testWidgets('a read-once message waits behind "Tap to open"', (tester) async {
    await tester.pumpWidget(
      _screen(MockChatRepository(delay: Duration.zero), _sara),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tap to open'), findsOneWidget);
    expect(find.text('It disappears after you read it'), findsOneWidget);
    expect(find.text('Read it once, then it is gone.'), findsNothing);
  });

  testWidgets('"Not now" does not open it', (tester) async {
    await tester.pumpWidget(
      _screen(MockChatRepository(delay: Duration.zero), _sara),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tap to open'));
    await tester.pumpAndSettle();
    expect(find.text('Open this message?'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Tap to open'), findsOneWidget);
  });

  testWidgets('opening shows the text, and it stays on screen for this visit',
      (tester) async {
    await tester.pumpWidget(
      _screen(MockChatRepository(delay: Duration.zero), _sara),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tap to open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-open')));
    await tester.pumpAndSettle();

    expect(find.text('Read it once, then it is gone.'), findsOneWidget);
    expect(find.text('Tap to open'), findsNothing);
  });

  testWidgets('a message the server erased shows a note', (tester) async {
    final repo = MockChatRepository(delay: Duration.zero);
    // Open it once, outside the screen: the mock erases it. The mock waits
    // with a real timer, so this must run outside the test's fake clock.
    await tester.runAsync(() async {
      final message = (await repo.messages('c3')).single;
      await repo.open(message);
    });

    await tester.pumpWidget(_screen(repo, _sara));
    await tester.pumpAndSettle();

    expect(find.text('This message disappeared'), findsOneWidget);
  });

  testWidgets('a changed friend key blocks the chat and offers the code',
      (tester) async {
    await tester.pumpWidget(_screen(_KeyChangedRepo(), _sara));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('key-changed')), findsOneWidget);
    expect(find.text('Compare safety code'), findsOneWidget);
  });

  testWidgets('bubble shows the opens left for a limited message',
      (tester) async {
    final message = ChatMessage(
      id: 'm1',
      conversationId: 'c1',
      text: '',
      fromMe: false,
      sentAt: DateTime(2026, 11, 29, 12),
      rules: const MessageRules(openLimit: 2),
      needsOpen: true,
      openCount: 1,
    );
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: MessageBubble(message: message))),
    );
    expect(find.text('1 open left'), findsOneWidget);
  });

  testWidgets('my message shows how many times it was opened', (tester) async {
    final message = ChatMessage(
      id: 'm2',
      conversationId: 'c1',
      text: 'secret',
      fromMe: true,
      sentAt: DateTime(2026, 11, 29, 12),
      rules: const MessageRules(openLimit: 3),
      openCount: 2,
    );
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: MessageBubble(message: message))),
    );
    expect(find.textContaining('opened 2 times'), findsOneWidget);
  });
}
