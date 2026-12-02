import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/models/chat_message.dart';
import 'package:enchat_pk/core/models/conversation.dart';
import 'package:enchat_pk/core/models/message_rules.dart';
import 'package:enchat_pk/features/chat/chat_screen.dart';
import 'package:enchat_pk/features/protection/protection_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// A repository whose message list we can change from the test.
class _FakeRepo implements ChatRepository {
  final List<ChatMessage> list = [];
  int fetches = 0;

  @override
  Future<List<Conversation>> conversations() async => [];

  @override
  Future<List<ChatMessage>> messages(String conversationId) async {
    fetches++;
    return List.of(list);
  }

  @override
  Future<String> open(ChatMessage message) async =>
      throw const ChatFailure('not used');

  @override
  Future<ChatMessage> send(String id, String text, MessageRules rules) async =>
      throw const ChatFailure('not used');
}

ChatMessage _msg(String id, String text) => ChatMessage(
      id: id,
      conversationId: 'c1',
      text: text,
      fromMe: false,
      sentAt: DateTime(2026, 11, 27, 12),
    );

void main() {
  testWidgets('new messages from the other person appear by themselves',
      (tester) async {
    final repo = _FakeRepo();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ChatRepository>.value(value: repo),
          ChangeNotifierProvider<ProtectionSettings>(
            create: (_) => ProtectionSettings(),
          ),
        ],
        child: MaterialApp(
          home: ChatScreen(
            conversation: Conversation(
              id: 'c1',
              handle: 'ayesha',
              lastMessage: '',
              lastActivity: DateTime(2026, 11, 27),
            ),
            pollInterval: const Duration(seconds: 1),
          ),
        ),
      ),
    );
    await tester.pump(); // first load
    await tester.pump();
    expect(find.text('Say hello'), findsOneWidget);

    repo.list.add(_msg('m1', 'are you there?'));
    await tester.pump(const Duration(seconds: 1)); // the timer fires
    await tester.pump(); // the fetch finishes

    expect(find.text('are you there?'), findsOneWidget);
    expect(repo.fetches, greaterThan(1));
  });
}
