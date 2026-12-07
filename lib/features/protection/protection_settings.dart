import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/storage/key_value_store.dart';

/// The six switches in the Protection Center.
enum ProtectionSwitch {
  meetToConnectOnly,
  blockScreenshots,
  hideChatsWhenIdle,
  privateKeyboard,
  appLock,
  unlockLog,
}

/// Ready-made combinations of switches.
enum ProtectionPreset { everyday, privateMode, maximum }

/// Remembers which switches are On or Off. Screens listen to it and redraw
/// when it changes. Owner: Fawad.
///
/// The switch positions are saved on the phone (through a [KeyValueStore]),
/// so they are still there after the app is closed. The switches start
/// really doing their job (blocking screenshots, locking the app) in chunk 5.
class ProtectionSettings extends ChangeNotifier {
  /// [_store] is where the positions are saved. Without one (tests, demo)
  /// nothing is saved. With [startOff] every switch starts Off (the real app
  /// does this: people turn on what they want, or follow the first-run guide).
  ProtectionSettings({this._store, bool startOff = false}) {
    _setAll(
      startOff ? const <ProtectionSwitch>{} : _presets[ProtectionPreset.privateMode]!,
    );
  }

  static const String storageKey = 'protection_switches';

  final KeyValueStore? _store;

  /// Reads the saved positions. Nothing saved (first run) or unreadable data
  /// keeps the Private preset.
  Future<void> load() async {
    final store = _store;
    if (store == null) return;
    try {
      final raw = await store.read(storageKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final on = decoded.whereType<String>().toSet();
      for (final s in ProtectionSwitch.values) {
        _values[s] = on.contains(s.name);
      }
      notifyListeners();
    } catch (_) {
      // Unreadable data: keep the defaults.
    }
  }

  Future<void> _save() async {
    final store = _store;
    if (store == null) return;
    try {
      final on = [
        for (final s in ProtectionSwitch.values)
          if (isOn(s)) s.name,
      ];
      await store.write(storageKey, jsonEncode(on));
    } catch (_) {
      // Saving is best effort; the switches still work in memory.
    }
  }

  /// Which switches are On for each preset.
  static const Map<ProtectionPreset, Set<ProtectionSwitch>> _presets = {
    ProtectionPreset.everyday: {
      ProtectionSwitch.meetToConnectOnly,
      ProtectionSwitch.privateKeyboard,
    },
    ProtectionPreset.privateMode: {
      ProtectionSwitch.meetToConnectOnly,
      ProtectionSwitch.blockScreenshots,
      ProtectionSwitch.privateKeyboard,
      ProtectionSwitch.unlockLog,
    },
    ProtectionPreset.maximum: {
      ProtectionSwitch.meetToConnectOnly,
      ProtectionSwitch.blockScreenshots,
      ProtectionSwitch.hideChatsWhenIdle,
      ProtectionSwitch.privateKeyboard,
      ProtectionSwitch.appLock,
      ProtectionSwitch.unlockLog,
    },
  };

  final Map<ProtectionSwitch, bool> _values = {
    for (final s in ProtectionSwitch.values) s: false,
  };

  bool isOn(ProtectionSwitch which) => _values[which] ?? false;

  /// True when no protection is switched On.
  bool get allOff => ProtectionSwitch.values.every((s) => !isOn(s));

  void setSwitch(ProtectionSwitch which, bool on) {
    if (isOn(which) == on) return;
    _values[which] = on;
    notifyListeners();
    unawaited(_save());
  }

  void applyPreset(ProtectionPreset preset) {
    _setAll(_presets[preset]!);
    notifyListeners();
    unawaited(_save());
  }

  /// The preset that matches the current switches, or null when the person
  /// has made their own mix ("Custom").
  ProtectionPreset? get currentPreset {
    for (final entry in _presets.entries) {
      final matches = ProtectionSwitch.values.every(
        (s) => isOn(s) == entry.value.contains(s),
      );
      if (matches) return entry.key;
    }
    return null;
  }

  void _setAll(Set<ProtectionSwitch> on) {
    for (final s in ProtectionSwitch.values) {
      _values[s] = on.contains(s);
    }
  }
}
