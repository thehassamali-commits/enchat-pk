import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'key_store.dart';

/// The real [KeyStore]: uses the Android Keystore through
/// `flutter_secure_storage`, so the private key is stored encrypted and is not
/// readable by other apps.
class SecureKeyStore implements KeyStore {
  SecureKeyStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<List<int>?> read(String name) async {
    final text = await _storage.read(key: name);
    return text == null ? null : base64.decode(text);
  }

  @override
  Future<void> write(String name, List<int> bytes) async {
    await _storage.write(key: name, value: base64.encode(bytes));
  }

  @override
  Future<void> deleteWithPrefix(String prefix) async {
    final all = await _storage.readAll();
    for (final name in all.keys) {
      if (name.startsWith(prefix)) await _storage.delete(key: name);
    }
  }
}
