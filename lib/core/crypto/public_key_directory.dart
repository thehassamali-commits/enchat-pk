/// The server's phone book of PUBLIC keys. It can hand out keys but it never
/// sees a private key. The Supabase version is in
/// `supabase_public_key_directory.dart`.
abstract class PublicKeyDirectory {
  /// Publishes my public key (base64, 32 bytes).
  Future<void> publish(String publicKeyBase64);

  /// The other person's public key in this chat (base64), or null if they have
  /// not published one yet.
  Future<String?> peerKey(String conversationId);
}
