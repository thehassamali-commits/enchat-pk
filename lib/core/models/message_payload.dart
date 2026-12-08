import 'dart:convert';

/// A short quote of the message being answered ("reply to").
class ReplyRef {
  const ReplyRef({
    required this.id,
    required this.snippet,
    required this.byAuthor,
  });

  /// The id of the message that is answered.
  final String id;

  /// The first words of that message, copied so no lookup is needed.
  final String snippet;

  /// True when the answered message was written by the person who wrote the
  /// reply (they answered themselves). The reader flips this to know who it
  /// is, because "me" is different for each phone.
  final bool byAuthor;

  static const int maxSnippet = 80;

  /// Makes a quote from a message text (long texts are shortened).
  static String shorten(String text) {
    final one = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return one.length <= maxSnippet ? one : '${one.substring(0, maxSnippet)}...';
  }
}

/// What is hidden inside the encrypted text of one message: the words, and
/// optionally the quote of the message that is answered.
///
/// A plain message is stored as just its words (exactly like before, so old
/// messages keep working). A reply is stored as a start mark (U+0001)
/// followed by a small JSON. It is all inside the encryption, so the server
/// never learns which message answers which.
class MessagePayload {
  const MessagePayload(this.text, [this.reply]);

  final String text;
  final ReplyRef? reply;

  static const String _mark = '\u0001';

  /// The text to encrypt.
  static String encode(String text, ReplyRef? reply) {
    if (reply == null) return text;
    return _mark +
        jsonEncode({
          't': text,
          'r': {'i': reply.id, 's': reply.snippet, 'a': reply.byAuthor},
        });
  }

  /// Reads a decrypted text. Never throws: anything unreadable is shown as
  /// plain text.
  static MessagePayload decode(String raw) {
    if (!raw.startsWith(_mark)) return MessagePayload(raw);
    try {
      final map = jsonDecode(raw.substring(1)) as Map<String, dynamic>;
      final r = map['r'] as Map<String, dynamic>?;
      return MessagePayload(
        (map['t'] as String?) ?? '',
        r == null
            ? null
            : ReplyRef(
                id: (r['i'] as String?) ?? '',
                snippet: (r['s'] as String?) ?? '',
                byAuthor: (r['a'] as bool?) ?? false,
              ),
      );
    } catch (_) {
      return MessagePayload(raw.substring(1));
    }
  }
}
