import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../chat/chat_repository.dart';
import 'key_store.dart';
import 'message_crypto.dart';

/// This phone's encryption identity: one key pair per signed-in person.
/// The secret seed is made once, kept in the [KeyStore], and never sent.
class IdentityService {
  IdentityService({
    required this._store,
    required this._crypto,
    required this._currentUserId,
    Random? random,
  })  : _random = random ?? Random.secure();

  final KeyStore _store;
  final MessageCrypto _crypto;
  final String? Function() _currentUserId;
  final Random _random;

  SimpleKeyPair? _cached;
  String? _cachedFor;

  Future<SimpleKeyPair> keyPair() async {
    final uid = _currentUserId();
    if (uid == null) throw const ChatFailure('Sign in first.');
    final cached = _cached;
    if (cached != null && _cachedFor == uid) return cached;

    final name = 'identity_seed_$uid';
    var seed = await _store.read(name);
    if (seed == null) {
      seed = List<int>.generate(32, (_) => _random.nextInt(256));
      await _store.write(name, seed);
    }
    final pair = await _crypto.keyPairFromSeed(seed);
    _cached = pair;
    _cachedFor = uid;
    return pair;
  }

  /// Forgets the key kept in memory (used after the panic wipe).
  void forget() {
    _cached = null;
    _cachedFor = null;
  }

  /// My public key (32 bytes).
  Future<List<int>> publicKey() async => _crypto.publicKeyOf(await keyPair());
}
