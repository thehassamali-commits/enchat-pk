import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/message_rules.dart';
import '../verified_contacts.dart';
import 'chat_repository.dart';

/// Turns one row of `my_conversations()` into a [Conversation].
Conversation conversationFromRow(
  Map<String, dynamic> row, {
  bool verified = false,
}) {
  final lastAt = (row['last_at'] ?? row['created_at']) as String;
  return Conversation(
    id: row['id'] as String,
    handle: row['other_handle'] as String,
    lastMessage: (row['last_body'] as String?) ?? 'No messages yet',
    lastActivity: DateTime.parse(lastAt).toLocal(),
    verified: verified,
  );
}

/// Turns one row of the `messages` table into a [ChatMessage].
ChatMessage messageFromRow(Map<String, dynamic> row, String myId) {
  final sealed = row['sealed_until'] as String?;
  return ChatMessage(
    id: row['id'] as String,
    conversationId: row['connection_id'] as String,
    text: row['body'] as String,
    fromMe: row['sender_id'] == myId,
    sentAt: DateTime.parse(row['created_at'] as String).toLocal(),
    rules: MessageRules(
      disappearAfterReading:
          (row['disappear_after_reading'] as bool?) ?? false,
      openLimit: row['open_limit'] as int?,
      sealedUntil: sealed == null ? null : DateTime.parse(sealed).toLocal(),
    ),
  );
}

/// Real chats stored in Supabase. Who may read what is decided by the
/// database rules (migrations 002 and 003), not by this file.
///
/// Until chunk 4 the text is stored readable on the server. The chat screen
/// says so honestly.
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client, {this._verified});

  final SupabaseClient _client;
  final VerifiedContacts? _verified;

  String get _me => _client.auth.currentUser?.id ?? '';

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
    try {
      final rows = await _client
          .from('messages')
          .select()
          .eq('connection_id', conversationId)
          .order('created_at', ascending: true);
      return [for (final row in rows) messageFromRow(row, _me)];
    } catch (_) {
      throw const ChatFailure(
        'Could not load this chat. Check your internet and try again.',
      );
    }
  }

  @override
  Future<ChatMessage> send(
    String conversationId,
    String text,
    MessageRules rules,
  ) async {
    try {
      final row = await _client
          .from('messages')
          .insert({
            'connection_id': conversationId,
            'sender_id': _me,
            'body': text,
            'disappear_after_reading': rules.disappearAfterReading,
            'open_limit': rules.openLimit,
            'sealed_until': rules.sealedUntil?.toUtc().toIso8601String(),
          })
          .select()
          .single();
      return messageFromRow(row, _me);
    } catch (_) {
      throw const ChatFailure(
        'Could not send. Check your internet and try again.',
      );
    }
  }
}
