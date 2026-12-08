/// How I am connected to a person I found.
enum Relation {
  /// Nothing yet: I can send a request.
  none,

  /// I sent a request and wait for the answer.
  sent,

  /// They sent me a request: I can accept it.
  received,

  /// We already have a chat.
  friends;

  static Relation parse(String? value) => switch (value) {
        'sent' => Relation.sent,
        'received' => Relation.received,
        'friends' => Relation.friends,
        _ => Relation.none,
      };
}

/// One person in the search results.
class FoundUser {
  const FoundUser({
    required this.id,
    required this.handle,
    this.avatarUrl,
    this.relation = Relation.none,
  });

  final String id;

  /// Without the @.
  final String handle;
  final String? avatarUrl;
  final Relation relation;

  FoundUser copyWith({Relation? relation}) => FoundUser(
        id: id,
        handle: handle,
        avatarUrl: avatarUrl,
        relation: relation ?? this.relation,
      );
}

/// One open friend request, coming to me or sent by me.
class FriendRequest {
  const FriendRequest({
    required this.id,
    required this.userId,
    required this.handle,
    required this.incoming,
    required this.createdAt,
    this.avatarUrl,
  });

  final String id;

  /// The other person's id.
  final String userId;
  final String handle;
  final bool incoming;
  final DateTime createdAt;
  final String? avatarUrl;
}
