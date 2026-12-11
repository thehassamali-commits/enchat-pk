import '../media/media_ref.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/message_payload.dart';
import '../models/message_rules.dart';
import 'chat_eraser.dart';
import 'chat_repository.dart';

/// Demo data kept in memory. Used for screens, tests and demo mode.
/// Nothing here is encrypted: it never leaves the phone.
class MockChatRepository implements ChatRepository, ChatEraser {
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

  /// The hidden text of messages that must be opened first.
  final Map<String, String> _secrets = {};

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
        needsOpen: true,
      ),
    ];
    _secrets['m-e'] = 'Read it once, then it is gone.';
  }

  /// Demo: a new friend (accepted request) gets a chat.
  void addConversation(String handle) {
    if (_conversations.any((c) => c.handle == handle)) return;
    _conversations.add(
      Conversation(
        id: 'chat-$handle',
        handle: handle,
        lastMessage: 'No messages yet',
        lastActivity: _clock(),
      ),
    );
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
    // Like the real server: a message that must be opened comes without text.
    return [
      for (final m in _messages[conversationId] ?? const <ChatMessage>[])
        m.needsOpen ? m.copyWith(text: '') : m,
    ];
  }

  @override
  Future<String> open(ChatMessage message) async {
    await Future<void>.delayed(delay);
    final list = _messages[message.conversationId];
    final index = list?.indexWhere((m) => m.id == message.id) ?? -1;
    if (list == null || index < 0 || list[index].gone) {
      throw const ChatFailure('This message is no longer available.');
    }
    final current = list[index];
    final text = _secrets[current.id] ?? current.text;
    final count = current.openCount + 1;
    final limit = current.rules.openLimit;
    final lastOpen = current.rules.disappearAfterReading ||
        (limit != null && count >= limit);
    list[index] = lastOpen
        ? current.copyWith(text: '', gone: true, needsOpen: false, openCount: count)
        : current.copyWith(openCount: count);
    if (lastOpen) _secrets.remove(current.id);
    return text;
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
      lastMessage: _lastLine(MessagePayload.decode(clean)),
      lastActivity: now,
      unread: 0,
    );
    return message;
  }

  String _lastLine(MessagePayload payload) {
    if (payload.text.isNotEmpty) return payload.text;
    final media = payload.media;
    if (media == null) return '';
    return media.kind == MediaKind.image ? 'Photo' : 'Voice note';
  }

  @override
  Future<void> deleteForMe(
    String conversationId,
    List<String> messageIds,
  ) async {
    await Future<void>.delayed(delay);
    _messages[conversationId]?.removeWhere((m) => messageIds.contains(m.id));
  }

  @override
  Future<void> deleteForEveryone(
    String conversationId,
    List<String> messageIds,
  ) async {
    await Future<void>.delayed(delay);
    final list = _messages[conversationId];
    if (list == null) return;
    for (var i = 0; i < list.length; i++) {
      final m = list[i];
      if (m.fromMe && messageIds.contains(m.id)) {
        list[i] = ChatMessage(
          id: m.id,
          conversationId: m.conversationId,
          text: '',
          fromMe: true,
          sentAt: m.sentAt,
          gone: true,
          deleted: true,
        );
      }
    }
  }

  @override
  Future<void> clearChat(String conversationId) async {
    await Future<void>.delayed(delay);
    _messages[conversationId]?.clear();
  }
}
