import 'package:supabase_flutter/supabase_flutter.dart';

import '../avatar_url.dart';
import '../crypto/e2ee_service.dart';
import '../crypto/message_crypto.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/message_rules.dart';
import '../verified_contacts.dart';
import 'chat_eraser.dart';
import 'chat_repository.dart';

/// Turns one row of `my_conversations()` into a [Conversation].
/// The server cannot read messages any more, so the list shows a fixed label.
Conversation conversationFromRow(
  Map<String, dynamic> row, {
  bool verified = false,
}) {
  final hasMessages = (row['has_messages'] as bool?) ?? false;
  return Conversation(
    id: row['id'] as String,
    handle: row['other_handle'] as String,
    lastMessage: hasMessages ? 'Encrypted message' : 'No messages yet',
    lastActivity: DateTime.parse(row['last_at'] as String).toLocal(),
    verified: verified,
    avatarUrl: avatarUrlFor(row['other_avatar'] as String?),
  );
}

/// Turns one row of `fetch_messages()` into a [ChatMessage]. [text] is the
/// already decrypted text (empty when the message must be opened or is gone).
ChatMessage messageFromFetchRow(
  Map<String, dynamic> row,
  String conversationId,
  String text,
) {
  final sealed = row['sealed_until'] as String?;
  return ChatMessage(
    id: row['message_id'] as String,
    conversationId: conversationId,
    text: text,
    fromMe: (row['from_me'] as bool?) ?? false,
    sentAt: DateTime.parse(row['created_at'] as String).toLocal(),
    senderId: row['sender_id'] as String,
    needsOpen: (row['needs_open'] as bool?) ?? false,
    gone: row['gone_at'] != null,
    openCount: (row['open_count'] as int?) ?? 0,
    deleted: (row['deleted'] as bool?) ?? false,
    rules: MessageRules(
      disappearAfterReading:
          (row['disappear_after_reading'] as bool?) ?? false,
      openLimit: row['open_limit'] as int?,
      sealedUntil: sealed == null ? null : DateTime.parse(sealed).toLocal(),
    ),
  );
}

/// Real, end-to-end encrypted chats in Supabase.
///
/// The phone encrypts before sending and decrypts after receiving
/// ([E2eeService]). The database only ever holds scrambled text and enforces
/// the rules (migration 004): who may read, sealed time, open limit,
/// disappear after reading.
class SupabaseChatRepository implements ChatRepository, ChatEraser {
  SupabaseChatRepository(
    this._client, {
    required this._e2ee,
    this._verified,
  });

  final SupabaseClient _client;
  final E2eeService _e2ee;
  final VerifiedContacts? _verified;

  @override
  Future<List<Conversation>> conversations() async {
    try {
      final rows = await _client.rpc('my_conversations') as List<dynamic>;
      return [
        for (final row in rows)
          conversationFromRow(
            row as Map<String, dynamic>,
            verified: _verified?.isVerified(
                  (row['other_handle'] as String?) ?? '',
                ) ??
                false,
          ),
      ];
    } catch (_) {
      throw const ChatFailure(
        'Could not load your chats. Check your internet and try again.',
      );
    }
  }

  @override
  Future<List<ChatMessage>> messages(String conversationId) async {
    final List<dynamic> rows;
    try {
      rows = await _client.rpc(
        'fetch_messages',
        params: {'p_conn': conversationId},
      ) as List<dynamic>;
    } catch (_) {
      throw const ChatFailure(
        'Could not load this chat. Check your internet and try again.',
      );
    }

    final result = <ChatMessage>[];
    var prepared = false;
    for (final item in rows) {
      final row = item as Map<String, dynamic>;
      final body = row['body'] as String?;
      var text = '';
      if (body != null) {
        if (!body.startsWith(MessageCrypto.version)) {
          text = 'Old message (sent before encryption was added)';
        } else {
          if (!prepared) {
            // Throws KeyChangedFailure / "friend has no key" for the screen.
            await _e2ee.prepare(conversationId);
            prepared = true;
          }
          try {
            text = await _e2ee.decrypt(
              conversationId,
              row['sender_id'] as String,
              body,
            );
          } on DecryptFailure {
            text = 'This message could not be decrypted.';
          }
        }
      }
      result.add(messageFromFetchRow(row, conversationId, text));
    }
    return result;
  }

  @override
  Future<ChatMessage> send(
    String conversationId,
    String text,
    MessageRules rules,
  ) async {
    final scrambled = await _e2ee.encrypt(conversationId, text);
    try {
      final result = await _client.rpc(
        'send_message',
        params: {
          'p_conn': conversationId,
          'p_body': scrambled,
          'p_disappear': rules.disappearAfterReading,
          'p_open_limit': rules.openLimit,
          'p_sealed_until': rules.sealedUntil?.toUtc().toIso8601String(),
        },
      ) as List<dynamic>;
      final row = result.first as Map<String, dynamic>;
      return ChatMessage(
        id: row['message_id'] as String,
        conversationId: conversationId,
        text: text,
        fromMe: true,
        sentAt: DateTime.parse(row['sent_at'] as String).toLocal(),
        rules: rules,
      );
    } catch (_) {
      throw const ChatFailure(
        'Could not send. Check your internet and try again.',
      );
    }
  }

  @override
  Future<String> open(ChatMessage message) async {
    final String? body;
    try {
      body = await _client.rpc(
        'open_message',
        params: {'p_msg': message.id},
      ) as String?;
    } on PostgrestException catch (e) {
      if (e.code == 'P0002') {
        throw const ChatFailure('This message is no longer available.');
      }
      throw const ChatFailure('Could not open this message. Try again.');
    } catch (_) {
      throw const ChatFailure(
        'Could not open this message. Check your internet and try again.',
      );
    }
    if (body == null) {
      throw const ChatFailure('This message is no longer available.');
    }
    try {
      return await _e2ee.decrypt(
        message.conversationId,
        message.senderId,
        body,
      );
    } on DecryptFailure {
      return 'This message could not be decrypted.';
    }
  }

  @override
  Future<void> deleteForMe(
    String conversationId,
    List<String> messageIds,
  ) async {
    try {
      await _client.rpc(
        'hide_messages',
        params: {'p_conn': conversationId, 'p_ids': messageIds},
      );
    } catch (e) {
      throw _eraseFailure(e, 'Could not delete.');
    }
  }

  @override
  Future<void> deleteForEveryone(
    String conversationId,
    List<String> messageIds,
  ) async {
    try {
      await _client.rpc(
        'delete_messages_for_everyone',
        params: {'p_conn': conversationId, 'p_ids': messageIds},
      );
    } catch (e) {
      throw _eraseFailure(e, 'Could not delete.');
    }
  }

  @override
  Future<void> clearChat(String conversationId) async {
    try {
      await _client.rpc('clear_chat', params: {'p_conn': conversationId});
    } catch (e) {
      throw _eraseFailure(e, 'Could not clear the chat.');
    }
  }

  /// A server answer is not "no internet": show what the server said, so a
  /// missing migration or a permission problem can be found quickly.
  ChatFailure _eraseFailure(Object e, String start) {
    if (e is PostgrestException) {
      final code = e.code == null ? '' : ' (${e.code})';
      return ChatFailure('$start The server said: ${e.message}$code');
    }
    return ChatFailure('$start Check your internet and try again.');
  }
}
