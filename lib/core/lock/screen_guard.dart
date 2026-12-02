import 'dart:async';

import 'package:flutter/services.dart';

import '../../features/protection/protection_settings.dart';

/// Turns the Android "secure window" on or off. While it is on, screenshots,
/// screen recording and the recent-apps preview show black (SEC-13).
abstract class ScreenGuard {
  Future<void> setSecure(bool on);
}

/// The real one: talks to `MainActivity.kt` (Android `FLAG_SECURE`).
class ChannelScreenGuard implements ScreenGuard {
  static const MethodChannel _channel = MethodChannel('pk.enchat/screen');

  @override
  Future<void> setSecure(bool on) async {
    try {
      await _channel.invokeMethod<void>('setSecure', {'on': on});
    } on MissingPluginException {
      // Not on Android (or in a test): nothing to do.
    } on PlatformException {
      // Ignore: the switch stays on in the app.
    }
  }
}

/// Keeps the secure window in step with the "Block screenshots" switch.
class ScreenBlocker {
  ScreenBlocker({required this._settings, required this._guard}) {
    _settings.addListener(_apply);
    _apply();
  }

  final ProtectionSettings _settings;
  final ScreenGuard _guard;
  bool? _last;

  void _apply() {
    final on = _settings.isOn(ProtectionSwitch.blockScreenshots);
    if (on == _last) return;
    _last = on;
    unawaited(_guard.setSecure(on));
  }

  void dispose() => _settings.removeListener(_apply);
}
