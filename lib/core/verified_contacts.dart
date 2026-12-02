import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'storage/key_value_store.dart';

/// Which friends this person has compared safety codes with.
/// It is remembered on the phone, so "Verified" is still there tomorrow.
class VerifiedContacts extends ChangeNotifier {
  VerifiedContacts(this._store);

  static const String storageKey = 'verified_contacts';

  final KeyValueStore _store;
  final Set<String> _handles = {};

  /// Reads the saved list. A broken or missing value just means "nobody yet".
  Future<void> load() async {
    try {
      final raw = await _store.read(storageKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _handles
          ..clear()
          ..addAll(decoded.whereType<String>());
        notifyListeners();
      }
    } catch (_) {
      // Unreadable data: start with an empty list.
    }
  }

  bool isVerified(String handle) => _handles.contains(handle.toLowerCase());

  Future<void> setVerified(String handle, bool verified) async {
    final key = handle.toLowerCase();
    final changed = verified ? _handles.add(key) : _handles.remove(key);
    if (!changed) return;
    notifyListeners();
    final sorted = _handles.toList()..sort();
    await _store.write(storageKey, jsonEncode(sorted));
  }

  /// Forgets every verified friend (used after the panic wipe).
  Future<void> clearAll() async {
    _handles.clear();
    notifyListeners();
    await _store.remove(storageKey);
  }
}
