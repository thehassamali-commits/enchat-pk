import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// The text could not be decrypted: wrong key, damaged, or changed on the way.
class DecryptFailure implements Exception {
  const DecryptFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// All the cryptography of enchat.pk in one small class, using only standard,
/// well-known building blocks from the `cryptography` package:
///
///  * X25519: two phones agree on a shared secret without sending it.
///  * HKDF-SHA256: turns that secret into a clean 256-bit message key
///    (different for every chat).
///  * AES-256-GCM: scrambles the text AND detects any change to it.
///
/// We do not invent any cipher. The stored text looks like
/// `v1.` + base64url( nonce(12) + scrambled text + tag(16) ).
class MessageCrypto {
  MessageCrypto()
      : _x25519 = X25519(),
        _aes = AesGcm.with256bits(),
        _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  /// Written at the start of every stored message. The server refuses text
  /// without it, and a later version can use `v2.`.
  static const String version = 'v1.';
  static const int nonceLength = 12;
  static const int macLength = 16;
  static const String _hkdfInfo = 'enchat.pk message key v1';

  final X25519 _x25519;
  final AesGcm _aes;
  final Hkdf _hkdf;

  /// The phone's key pair from a 32-byte secret seed (kept on the phone).
  Future<SimpleKeyPair> keyPairFromSeed(List<int> seed) =>
      _x25519.newKeyPairFromSeed(seed);

  /// The public half (32 bytes). Safe to publish.
  Future<List<int>> publicKeyOf(SimpleKeyPair pair) async {
    final publicKey = await pair.extractPublicKey();
    return publicKey.bytes;
  }

  /// The message key for ONE chat. Both phones compute the same key:
  /// my private key + their public key = their private key + my public key.
  Future<SecretKey> conversationKey({
    required SimpleKeyPair mine,
    required List<int> theirPublicKey,
    required String conversationId,
  }) async {
    final shared = await _x25519.sharedSecretKey(
      keyPair: mine,
      remotePublicKey: SimplePublicKey(
        theirPublicKey,
        type: KeyPairType.x25519,
      ),
    );
    return _hkdf.deriveKey(
      secretKey: shared,
      nonce: utf8.encode(conversationId), // used as the HKDF salt
      info: utf8.encode(_hkdfInfo),
    );
  }

  /// "Extra data" that is not hidden but is protected: if the server moves a
  /// message to another chat or changes its sender, decrypting fails.
  List<int> aad(String conversationId, String senderId) =>
      utf8.encode('$conversationId|$senderId');

  /// Scrambles [text]. [nonce] is only for tests; normally it is random.
  Future<String> encrypt({
    required String text,
    required SecretKey key,
    required List<int> aad,
    List<int>? nonce,
  }) async {
    final box = await _aes.encrypt(
      utf8.encode(text),
      secretKey: key,
      aad: aad,
      nonce: nonce,
    );
    final packed = base64Url.encode(box.concatenation()).replaceAll('=', '');
    return '$version$packed';
  }

  /// Unscrambles a stored message. Throws [DecryptFailure] if anything is
  /// wrong (wrong key, damaged, or changed by someone).
  Future<String> decrypt({
    required String body,
    required SecretKey key,
    required List<int> aad,
  }) async {
    if (!body.startsWith(version)) {
      throw const DecryptFailure('This is not an encrypted message.');
    }
    try {
      final bytes = base64Url.decode(
        base64Url.normalize(body.substring(version.length)),
      );
      final box = SecretBox.fromConcatenation(
        bytes,
        nonceLength: nonceLength,
        macLength: macLength,
      );
      final clear = await _aes.decrypt(box, secretKey: key, aad: aad);
      return utf8.decode(clear);
    } catch (_) {
      throw const DecryptFailure('This message could not be decrypted.');
    }
  }
}
