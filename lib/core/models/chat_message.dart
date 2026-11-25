import 'message_rules.dart';

/// One message inside a chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.text,
    required this.fromMe,
    required this.sentAt,
    this.rules = const MessageRules(),
  });

  final String id;
  final String conversationId;
  final String text;
  final bool fromMe;
  final DateTime sentAt;
  final MessageRules rules;

  /// A message from the other person that is still sealed.
  /// (The sender always sees their own message.)
  bool isLockedFor(DateTime now) {
    final sealed = rules.sealedUntil;
    return !fromMe && sealed != null && sealed.isAfter(now);
  }
}
