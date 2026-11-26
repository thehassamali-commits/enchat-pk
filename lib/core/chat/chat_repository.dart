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

/// Everything the chat screens need from "the backend".
/// Screens only know this interface. Today a mock answers (demo data);
/// in chunk 3 a Supabase version replaces it and no screen changes.
abstract class ChatRepository {
  /// The Chats list, newest activity first.
  Future<List<Conversation>> conversations();

  /// The messages of one chat, oldest first.
  Future<List<ChatMessage>> messages(String conversationId);

  /// Send a message with its rules. Throws [ChatFailure] if it cannot be sent.
  Future<ChatMessage> send(
    String conversationId,
    String text,
    MessageRules rules,
  );
}
