import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/message_rules.dart';
import 'chat_repository.dart';

/// Demo data kept in memory. Used for screens and tests until chunk 3.
class MockChatRepository implements ChatRepository {
  MockChatRepository({
    this.delay = const Duration(milliseconds: 300),
    this.empty = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    if (!empty) _seed();
  }

  /// A fake waiting time so loading spinners can be seen.
  final Duration delay;

  /// When true there are no chats at all (to see the empty screen).
  final bool empty;

  final DateTime Function() _clock;
  final List<Conversation> _conversations = [];
  final Map<String, List<ChatMessage>> _messages = {};
  int _nextId = 1;

  void _seed() {
    final now = _clock();
    _conversations.addAll([
      Conversation(
        id: 'c1',
        handle: 'ayesha',
        lastMessage: 'Sealed message',
        lastActivity: now.subtract(const Duration(minutes: 20)),
        unread: 1,
        verified: true,
      ),
      Conversation(
        id: 'c2',
        handle: 'bilal',
        lastMessage: 'Ok, deal.',
        lastActivity: now.subtract(const Duration(hours: 3)),
      ),
      Conversation(
        id: 'c3',
        handle: 'sara.k',
        lastMessage: 'Read it once, then it is gone.',
        lastActivity: now.subtract(const Duration(days: 1)),
      ),
    ]);
    _messages['c1'] = [
      ChatMessage(
        id: 'm-a',
        conversationId: 'c1',
        text: 'Salam! Did you reach home?',
        fromMe: false,
        sentAt: now.subtract(const Duration(hours: 2)),
      ),
      ChatMessage(
        id: 'm-b',
        conversationId: 'c1',
        text: 'Yes, just now. I will send the file tonight.',
        fromMe: true,
        sentAt: now.subtract(const Duration(minutes: 110)),
      ),
      ChatMessage(
        id: 'm-c',
        conversationId: 'c1',
        text: 'Happy birthday! (opens later)',
        fromMe: false,
        sentAt: now.subtract(const Duration(minutes: 20)),
        rules: MessageRules(sealedUntil: now.add(const Duration(hours: 3))),
      ),
    ];
    _messages['c2'] = [
      ChatMessage(
        id: 'm-d',
        conversationId: 'c2',
        text: 'Ok, deal.',
        fromMe: false,
        sentAt: now.subtract(const Duration(hours: 3)),
      ),
    ];
    _messages['c3'] = [
      ChatMessage(
        id: 'm-e',
        conversationId: 'c3',
        text: 'Read it once, then it is gone.',
        fromMe: false,
        sentAt: now.subtract(const Duration(days: 1)),
        rules: const MessageRules(disappearAfterReading: true, openLimit: 1),
      ),
    ];
  }

  @override
  Future<List<Conversation>> conversations() async {
    await Future<void>.delayed(delay);
    final list = List<Conversation>.of(_conversations)
      ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    return list;
  }

  @override
  Future<List<ChatMessage>> messages(String conversationId) async {
    await Future<void>.delayed(delay);
    return List<ChatMessage>.of(_messages[conversationId] ?? const []);
  }

  @override
  Future<ChatMessage> send(
    String conversationId,
    String text,
    MessageRules rules,
  ) async {
    await Future<void>.delayed(delay);
    final clean = text.trim();
    if (clean.isEmpty) throw const ChatFailure('Write a message first.');
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index < 0) throw const ChatFailure('This chat was not found.');

    final now = _clock();
    final message = ChatMessage(
      id: 'm${_nextId++}',
      conversationId: conversationId,
      text: clean,
      fromMe: true,
      sentAt: now,
      rules: rules,
    );
    _messages.putIfAbsent(conversationId, () => []).add(message);
    _conversations[index] = _conversations[index].copyWith(
      lastMessage: clean,
      lastActivity: now,
      unread: 0,
    );
    return message;
  }
}
