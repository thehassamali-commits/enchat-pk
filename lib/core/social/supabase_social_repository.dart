import 'package:supabase_flutter/supabase_flutter.dart';

import '../avatar_url.dart';
import 'social_models.dart';
import 'social_repository.dart';

/// Real search and friend requests. Every rule (rate limit, hidden people,
/// only the receiver can answer) is enforced in the database by migration
/// 007. This file only calls the functions.
class SupabaseSocialRepository implements SocialRepository {
  SupabaseSocialRepository(this._client);

  final SupabaseClient _client;

  SocialFailure _failure(Object error, {String fallback = 'Try again.'}) {
    if (error is PostgrestException) {
      switch (error.code) {
        case 'P0003':
          return const SocialFailure(
            'Too many searches. Wait a few minutes and try again.',
          );
        case 'P0004':
          return const SocialFailure(
            'You cannot send a request to this person right now.',
          );
        case 'P0005':
          return const SocialFailure(
            'You have too many open requests. Cancel some first.',
          );
        case 'P0002':
          return const SocialFailure('This person or request is not available.');
      }
      return SocialFailure(fallback);
    }
    return const SocialFailure(
      'Could not reach the server. Check your internet and try again.',
    );
  }

  @override
  Future<List<FoundUser>> search(String query) async {
    try {
      final rows = await _client.rpc(
        'search_users',
        params: {'p_query': query.trim()},
      ) as List<dynamic>;
      return [
        for (final item in rows)
          FoundUser(
            id: (item as Map<String, dynamic>)['found_id'] as String,
            handle: item['found_handle'] as String,
            avatarUrl: avatarUrlFor(item['found_avatar'] as String?),
            relation: Relation.parse(item['relation'] as String?),
          ),
      ];
    } catch (e) {
      throw _failure(e, fallback: 'Could not search. Try again.');
    }
  }

  @override
  Future<Relation> sendRequest(FoundUser user) async {
    try {
      final result = await _client.rpc(
        'send_friend_request',
        params: {'p_user': user.id},
      );
      return result == 'requested' ? Relation.sent : Relation.friends;
    } catch (e) {
      throw _failure(e, fallback: 'Could not send the request. Try again.');
    }
  }

  @override
  Future<List<FriendRequest>> requests() async {
    try {
      final rows = await _client.rpc('my_friend_requests') as List<dynamic>;
      return [
        for (final item in rows)
          FriendRequest(
            id: (item as Map<String, dynamic>)['request_id'] as String,
            userId: item['other_id'] as String,
            handle: item['other_handle'] as String,
            avatarUrl: avatarUrlFor(item['other_avatar'] as String?),
            incoming: (item['incoming'] as bool?) ?? false,
            createdAt: DateTime.parse(item['created_at'] as String).toLocal(),
          ),
      ];
    } catch (e) {
      throw _failure(e, fallback: 'Could not load requests. Try again.');
    }
  }

  @override
  Future<String?> respond(String requestId, {required bool accept}) async {
    try {
      final result = await _client.rpc(
        'respond_friend_request',
        params: {'p_id': requestId, 'p_accept': accept},
      );
      return result as String?;
    } catch (e) {
      throw _failure(e, fallback: 'Could not answer the request. Try again.');
    }
  }

  @override
  Future<void> cancel(String requestId) async {
    try {
      await _client.rpc('cancel_friend_request', params: {'p_id': requestId});
    } catch (e) {
      throw _failure(e, fallback: 'Could not cancel the request. Try again.');
    }
  }

  @override
  Future<bool> discoverable() async {
    try {
      return (await _client.rpc('am_i_discoverable')) != false;
    } catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<void> setDiscoverable(bool on) async {
    try {
      await _client.rpc('set_discoverable', params: {'p_on': on});
    } catch (e) {
      throw _failure(e, fallback: 'Could not save. Try again.');
    }
  }
}
