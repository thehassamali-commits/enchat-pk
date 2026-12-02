import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/message_rules.dart';

/// A problem the screen can show to the person in plain words.
class ChatFailure implements Exception {
  const ChatFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The friend's encryption key is different from the one we remembered.
/// Either they changed phone, or somebody is between you. The person must
/// compare the safety code in person before going on.
class KeyChangedFailure extends ChatFailure {
  const KeyChangedFailure()
      : super(
          'The safety code with this friend has changed. They may have a '
          'new phone, or someone may be listening in. Open the safety '
          'code and compare it in person before you send anything.',
        );
}

/// Everything the chat screens need from "the backend".
/// Screens only know this interface. Demo data (mock) or the real Supabase
/// version answer; no screen changes between them.
abstract class ChatRepository {
  /// The Chats list, newest activity first.
  Future<List<Conversation>> conversations();

  /// The messages of one chat, oldest first. A message that has an open limit
  /// or "disappear after reading" comes with [ChatMessage.needsOpen] and no
  /// text: call [open] to read it.
  Future<List<ChatMessage>> messages(String conversationId);

  /// Send a message with its rules. Throws [ChatFailure] if it cannot be sent.
  Future<ChatMessage> send(
    String conversationId,
    String text,
    MessageRules rules,
  );

  /// Opens a message that [ChatMessage.needsOpen]. The server counts this
  /// open, and may erase the message afterwards. Returns the text.
  /// Throws [ChatFailure] if the message is gone or cannot be opened.
  Future<String> open(ChatMessage message);
}
