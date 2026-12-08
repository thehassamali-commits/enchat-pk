/// One line in the Chats list.
class Conversation {
  const Conversation({
    required this.id,
    required this.handle,
    required this.lastMessage,
    required this.lastActivity,
    this.unread = 0,
    this.verified = false,
    this.avatarUrl,
  });

  final String id;

  /// The other person's handle, without the @.
  final String handle;
  final String lastMessage;
  final DateTime lastActivity;
  final int unread;

  /// True after both people compared their safety codes.
  final bool verified;

  /// The friend's profile picture, or null.
  final String? avatarUrl;

  Conversation copyWith({
    String? lastMessage,
    DateTime? lastActivity,
    int? unread,
    bool? verified,
  }) {
    return Conversation(
      id: id,
      handle: handle,
      lastMessage: lastMessage ?? this.lastMessage,
      lastActivity: lastActivity ?? this.lastActivity,
      unread: unread ?? this.unread,
      verified: verified ?? this.verified,
      avatarUrl: avatarUrl,
    );
  }
}
