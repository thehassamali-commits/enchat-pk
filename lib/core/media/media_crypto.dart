import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../crypto/message_crypto.dart' show DecryptFailure;

/// Scrambles one attachment with AES-256-GCM and a NEW random key per file.
///
/// The key is not stored anywhere on the server: it is written inside the
/// encrypted message text, so only the two people in the chat can unlock the
/// file. The storage path is mixed into the check ("aad"), so the server
/// cannot hand out a different file under this path. Owner: Hassam.
class MediaCrypto {
  MediaCrypto() : _aes = AesGcm.with256bits();

  final AesGcm _aes;

  List<int> _aad(String path) => utf8.encode('enchat.media|$path');

  /// Returns the scrambled file (`nonce(12) + data + tag(16)`) and its key.
  Future<({Uint8List blob, String key})> encrypt(
    List<int> bytes,
    String path,
  ) async {
    final key = await _aes.newSecretKey();
    final box = await _aes.encrypt(
      bytes,
      secretKey: key,
      aad: _aad(path),
    );
    return (
      blob: Uint8List.fromList(box.concatenation()),
      key: base64.encode(await key.extractBytes()),
    );
  }

  /// Unscrambles a file. Throws [DecryptFailure] if the key is wrong or the
  /// file was changed.
  Future<Uint8List> decrypt(
    List<int> blob,
    String keyBase64,
    String path,
  ) async {
    try {
      final box = SecretBox.fromConcatenation(
        blob,
        nonceLength: 12,
        macLength: 16,
      );
      final clear = await _aes.decrypt(
        box,
        secretKey: SecretKey(base64.decode(keyBase64)),
        aad: _aad(path),
      );
      return Uint8List.fromList(clear);
    } catch (_) {
      throw const DecryptFailure('This file could not be decrypted.');
    }
  }
}
