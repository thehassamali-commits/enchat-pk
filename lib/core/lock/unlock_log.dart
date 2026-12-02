import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../storage/key_value_store.dart';

/// One try to open the app.
class UnlockEntry {
  const UnlockEntry({required this.at, required this.success});

  final DateTime at;
  final bool success;
}

/// The "Unlock attempt log" (Protection Center switch, SEC-13). It keeps the
/// last [maxEntries] tries, newest first, only times and a yes/no. It never
/// stores the PIN that was typed.
class UnlockLog extends ChangeNotifier {
  UnlockLog(this._store, {DateTime Function()? clock, this.maxEntries = 20})
      : _clock = clock ?? DateTime.now;

  static const String storageKey = 'unlock_log';

  final KeyValueStore _store;
  final DateTime Function() _clock;
  final int maxEntries;
  final List<UnlockEntry> _entries = [];

  /// Newest first.
  List<UnlockEntry> get entries => List.unmodifiable(_entries);

  Future<void> load() async {
    try {
      final raw = await _store.read(storageKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      _entries.clear();
      for (final item in decoded) {
        if (item is Map && item['t'] is int && item['ok'] is bool) {
          _entries.add(
            UnlockEntry(
              at: DateTime.fromMillisecondsSinceEpoch(item['t'] as int),
              success: item['ok'] as bool,
            ),
          );
        }
      }
      notifyListeners();
    } catch (_) {
      // Unreadable data: start with an empty log.
    }
  }

  Future<void> record({required bool success}) async {
    _entries.insert(0, UnlockEntry(at: _clock(), success: success));
    while (_entries.length > maxEntries) {
      _entries.removeLast();
    }
    notifyListeners();
    try {
      final data = [
        for (final e in _entries)
          {'t': e.at.millisecondsSinceEpoch, 'ok': e.success},
      ];
      await _store.write(storageKey, jsonEncode(data));
    } catch (_) {
      // Saving is best effort.
    }
  }
}
