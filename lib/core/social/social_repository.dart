import 'social_models.dart';

/// A problem the screen can show in plain words.
class SocialFailure implements Exception {
  const SocialFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Finding people and friend requests. Screens only know this interface:
/// a demo version (mock) or the real Supabase one answers.
abstract class SocialRepository {
  /// People whose handle starts with [query] (3 letters or more), or the one
  /// person with exactly this email. People who switched "Let people find
  /// me" off never show up.
  Future<List<FoundUser>> search(String query);

  /// Sends a request. Returns the new relation: [Relation.sent], or
  /// [Relation.friends] when they had already asked me.
  Future<Relation> sendRequest(FoundUser user);

  /// All open requests, both directions, newest first.
  Future<List<FriendRequest>> requests();

  /// Accepts or declines a request that came to me. Returns the new chat's id
  /// when accepted.
  Future<String?> respond(String requestId, {required bool accept});

  /// Takes back a request I sent.
  Future<void> cancel(String requestId);

  /// Can other people find me?
  Future<bool> discoverable();

  Future<void> setDiscoverable(bool on);
}
