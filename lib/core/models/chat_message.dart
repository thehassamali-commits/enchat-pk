import '../media/media_ref.dart';
import 'message_payload.dart';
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
    this.senderId = '',
    this.needsOpen = false,
    this.gone = false,
    this.openCount = 0,
    this.deleted = false,
  });

  final String id;
  final String conversationId;
  final String text;
  final bool fromMe;
  final DateTime sentAt;
  final MessageRules rules;

  /// Who wrote it (needed to decrypt). Empty in demo data.
  final String senderId;

  /// The server keeps the text back until the person taps "open" (the message
  /// has an open limit or disappears after reading).
  final bool needsOpen;

  /// The server erased the text (read once, or the open limit was reached).
  final bool gone;

  /// How many times the receiver opened it.
  final int openCount;

  /// The sender deleted it for everybody (shown as a short note).
  final bool deleted;

  /// The words and the optional quote, read from the (decrypted) text.
  MessagePayload get payload => MessagePayload.decode(text);

  /// Just the words, without the hidden quote data.
  String get shownText => payload.text;

  /// The picture or voice note this message carries, if any.
  MediaRef? get media => payload.media;

  /// A short line for quotes: the words, or the kind of attachment.
  String get preview {
    final words = shownText;
    if (words.isNotEmpty) return words;
    final m = media;
    if (m == null) return '';
    return m.kind == MediaKind.image ? 'Photo' : 'Voice note';
  }

  /// A message from the other person that is still sealed.
  /// (The sender always sees their own message.)
  bool isLockedFor(DateTime now) {
    final sealed = rules.sealedUntil;
    return !fromMe && sealed != null && sealed.isAfter(now);
  }

  /// How many opens are left, or null when there is no limit.
  int? get opensLeft {
    final limit = rules.openLimit;
    return limit == null ? null : (limit - openCount).clamp(0, limit);
  }

  ChatMessage copyWith({
    String? text,
    bool? needsOpen,
    bool? gone,
    int? openCount,
  }) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      text: text ?? this.text,
      fromMe: fromMe,
      sentAt: sentAt,
      rules: rules,
      senderId: senderId,
      needsOpen: needsOpen ?? this.needsOpen,
      gone: gone ?? this.gone,
      openCount: openCount ?? this.openCount,
      deleted: deleted,
    );
  }
}
