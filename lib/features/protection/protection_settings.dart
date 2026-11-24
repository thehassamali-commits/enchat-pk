import 'package:flutter/foundation.dart';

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
/// For now the values live only in memory. Saving them on the phone comes
/// in a later chunk, and the switches start really doing their job
/// (blocking screenshots, locking the app) in chunk 5.
class ProtectionSettings extends ChangeNotifier {
  ProtectionSettings() {
    _setAll(_presets[ProtectionPreset.privateMode]!);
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

  void setSwitch(ProtectionSwitch which, bool on) {
    if (isOn(which) == on) return;
    _values[which] = on;
    notifyListeners();
  }

  void applyPreset(ProtectionPreset preset) {
    _setAll(_presets[preset]!);
    notifyListeners();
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
