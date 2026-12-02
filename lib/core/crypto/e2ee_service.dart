import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import '../chat/chat_repository.dart';
import '../storage/key_value_store.dart';
import 'identity_service.dart';
import 'message_crypto.dart';
import 'pair_digest.dart';
import 'public_key_directory.dart';

/// What the Safety code screen needs to show.
class SafetyInfo {
  const SafetyInfo({required this.digest, required this.changed});

  /// 64 bytes, see `pairDigest`.
  final List<int> digest;

  /// True when the friend's key is different from the one remembered before.
  final bool changed;
}

/// The small part of [E2eeService] the Safety code screen uses, so the screen
/// can be tested with a fake.
abstract class SafetyKeys {
  Future<SafetyInfo> safetyInfo(String conversationId);
  Future<void> trustCurrentPeerKey(String conversationId);
}

class _Peer {
  const _Peer(this.bytes, this.base64Text, this.fetchedAt);

  final List<int> bytes;
  final String base64Text;
  final DateTime fetchedAt;
}

/// End-to-end encryption for chats, the one object the rest of the app uses.
///
/// What it guarantees:
///  * the private key never leaves the phone;
///  * the first public key we see for a friend is remembered ("pinned"). If
///    the server later shows a DIFFERENT key, we refuse to send or read and
///    show the "safety code changed" warning until the person compares the
///    safety code and chooses "Codes match" (that calls
///    [trustCurrentPeerKey]).
///
/// What it does not do (be honest in the viva): there is no ratchet, so there
/// is no forward secrecy. Whoever steals a phone's private key can read that
/// chat's old and new messages.
class E2eeService implements SafetyKeys {
  E2eeService({
    required this._identity,
    required this._directory,
    required this._pins,
    required this._currentUserId,
    MessageCrypto? crypto,
    DateTime Function()? clock,
    this.peerKeyRefresh = const Duration(seconds: 30),
  })  : _crypto = crypto ?? MessageCrypto(),
        _clock = clock ?? DateTime.now;

  final IdentityService _identity;
  final PublicKeyDirectory _directory;
  final KeyValueStore _pins;
  final String? Function() _currentUserId;
  final MessageCrypto _crypto;
  final DateTime Function() _clock;

  /// How long a fetched friend key is trusted before asking the server again.
  final Duration peerKeyRefresh;

  final Map<String, _Peer> _peers = {};
  final Map<String, ({String peer, SecretKey key})> _keys = {};

  String get _me {
    final id = _currentUserId();
    if (id == null) throw const ChatFailure('Sign in first.');
    return id;
  }

  String _pinName(String conversationId) => 'peer_pin_${_me}_$conversationId';

  /// Makes my key pair (first time only) and publishes the public key.
  /// Safe to call every time the app starts or someone signs in.
  Future<void> ensureKeyPublished() async {
    final publicKey = await _identity.publicKey();
    await _directory.publish(base64.encode(publicKey));
  }

  Future<_Peer> _peer(String conversationId) async {
    final cached = _peers[conversationId];
    final now = _clock();
    if (cached != null && now.difference(cached.fetchedAt) < peerKeyRefresh) {
      return cached;
    }
    final text = await _directory.peerKey(conversationId);
    if (text == null) {
      throw const ChatFailure(
        'Your friend has not turned on encryption yet. '
        'Ask them to open the latest version of the app.',
      );
    }
    final List<int> bytes;
    try {
      bytes = base64.decode(text);
    } on FormatException {
      throw const ChatFailure('The server sent a damaged key.');
    }
    if (bytes.length != 32) {
      throw const ChatFailure('The server sent a damaged key.');
    }

    // Trust on first use: remember the first key, refuse a different one.
    final pinned = await _pins.read(_pinName(conversationId));
    if (pinned == null) {
      await _pins.write(_pinName(conversationId), text);
    } else if (pinned != text) {
      _peers.remove(conversationId);
      throw const KeyChangedFailure();
    }
    final peer = _Peer(bytes, text, now);
    _peers[conversationId] = peer;
    return peer;
  }

  Future<SecretKey> _key(String conversationId) async {
    final peer = await _peer(conversationId);
    final existing = _keys[conversationId];
    if (existing != null && existing.peer == peer.base64Text) {
      return existing.key;
    }
    final key = await _crypto.conversationKey(
      mine: await _identity.keyPair(),
      theirPublicKey: peer.bytes,
      conversationId: conversationId,
    );
    _keys[conversationId] = (peer: peer.base64Text, key: key);
    return key;
  }

  /// Forgets every key held in memory (used after the panic wipe).
  void forgetEverything() {
    _peers.clear();
    _keys.clear();
    _identity.forget();
  }

  /// Checks the friend's key now (throws if it changed or is missing).
  Future<void> prepare(String conversationId) async {
    await _key(conversationId);
  }

  /// Encrypts a message I am sending. Returns the text to store.
  Future<String> encrypt(String conversationId, String text) async {
    final key = await _key(conversationId);
    return _crypto.encrypt(
      text: text,
      key: key,
      aad: _crypto.aad(conversationId, _me),
    );
  }

  /// Decrypts a stored message written by [senderId].
  /// Throws [DecryptFailure] if it was damaged or changed.
  Future<String> decrypt(
    String conversationId,
    String senderId,
    String body,
  ) async {
    final key = await _key(conversationId);
    return _crypto.decrypt(
      body: body,
      key: key,
      aad: _crypto.aad(conversationId, senderId),
    );
  }

  /// What the Safety code screen shows. It always uses the key the server
  /// shows RIGHT NOW (ignoring the remembered one), so the person can compare
  /// the NEW code when a friend's key changed. [SafetyInfo.changed] says
  /// whether that key differs from the one remembered earlier.
  @override
  Future<SafetyInfo> safetyInfo(String conversationId) async {
    final text = await _directory.peerKey(conversationId);
    if (text == null) {
      throw const ChatFailure('Your friend has not turned on encryption yet.');
    }
    final List<int> bytes;
    try {
      bytes = base64.decode(text);
    } on FormatException {
      throw const ChatFailure('The server sent a damaged key.');
    }
    if (bytes.length != 32) {
      throw const ChatFailure('The server sent a damaged key.');
    }
    final mine = await _identity.publicKey();
    final pinned = await _pins.read(_pinName(conversationId));
    return SafetyInfo(
      digest: await pairDigest(mine, bytes),
      changed: pinned != null && pinned != text,
    );
  }

  /// Called after the person compared the safety code and it matched: accept
  /// the friend's CURRENT key as the trusted one.
  @override
  Future<void> trustCurrentPeerKey(String conversationId) async {
    _peers.remove(conversationId);
    _keys.remove(conversationId);
    final text = await _directory.peerKey(conversationId);
    if (text == null) {
      throw const ChatFailure('Your friend has not turned on encryption yet.');
    }
    await _pins.write(_pinName(conversationId), text);
  }
}
