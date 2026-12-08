/// Deleting messages. A second, small interface next to [ChatRepository], so
/// the chat screen can offer "Delete" only when the repository supports it.
abstract class ChatEraser {
  /// Hides these messages on THIS phone's account only. The other person
  /// still has them.
  Future<void> deleteForMe(String conversationId, List<String> messageIds);

  /// Deletes messages I SENT for both people. Messages written by the other
  /// person are ignored by the server.
  Future<void> deleteForEveryone(
    String conversationId,
    List<String> messageIds,
  );

  /// Hides every message of this chat for me.
  Future<void> clearChat(String conversationId);
}
