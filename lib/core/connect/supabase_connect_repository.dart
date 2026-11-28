import 'package:supabase_flutter/supabase_flutter.dart';

import 'connect_repository.dart';

/// Real connecting. The rules (one use, 5 minutes, not your own code) are
/// enforced in the database by `create_connect_code` and
/// `redeem_connect_code` (migration 003), not here. This file only calls them.
class SupabaseConnectRepository implements ConnectRepository {
  SupabaseConnectRepository(this._client, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final SupabaseClient _client;
  final DateTime Function() _clock;

  @override
  Future<ConnectCode> createCode() async {
    try {
      final result = await _client.rpc('create_connect_code');
      return ConnectCode(
        code: result as String,
        // The server enforces the real 5 minutes; this is only for display.
        expiresAt: _clock().add(const Duration(minutes: 5)),
      );
    } catch (_) {
      throw const ConnectFailure(
        'Could not make a code. Check your internet and try again.',
      );
    }
  }

  @override
  Future<String> redeem(String code) async {
    try {
      final result = await _client.rpc(
        'redeem_connect_code',
        params: {'c': code},
      );
      return result as String;
    } on PostgrestException catch (e) {
      if (e.code == 'P0002') {
        throw const ConnectFailure(
          'That code is wrong, already used or expired. '
          'Ask your friend to show a new one.',
        );
      }
      throw const ConnectFailure('Could not connect. Try again.');
    } catch (_) {
      throw const ConnectFailure(
        'Could not connect. Check your internet and try again.',
      );
    }
  }
}
