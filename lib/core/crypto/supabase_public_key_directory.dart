import 'package:supabase_flutter/supabase_flutter.dart';

import '../chat/chat_repository.dart';
import 'public_key_directory.dart';

/// Calls `publish_public_key` and `peer_public_key` (migration 004).
class SupabasePublicKeyDirectory implements PublicKeyDirectory {
  SupabasePublicKeyDirectory(this._client);

  final SupabaseClient _client;

  @override
  Future<void> publish(String publicKeyBase64) async {
    try {
      await _client.rpc('publish_public_key', params: {'p_key': publicKeyBase64});
    } catch (_) {
      throw const ChatFailure(
        'Could not set up encryption. Check your internet and try again.',
      );
    }
  }

  @override
  Future<String?> peerKey(String conversationId) async {
    try {
      final result = await _client.rpc(
        'peer_public_key',
        params: {'p_conn': conversationId},
      );
      return result as String?;
    } catch (_) {
      throw const ChatFailure(
        'Could not get your friend\'s key. Check your internet and try again.',
      );
    }
  }
}
