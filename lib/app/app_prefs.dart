
import 'package:flutter/foundation.dart';

import '../core/storage/key_value_store.dart';

/// Which look the person chose.
enum AppThemeMode { system, light, dark }

/// Small choices that are kept on the phone: the look (light, dark or follow
/// the phone) and whether the first-run guide has been seen. Owner: Hassam.
class AppPrefs extends ChangeNotifier {
  /// [tourSeen] true means the first-run guide is treated as already seen
  /// (tests and demo mode).
  AppPrefs({this._store, bool tourSeen = false})
      : _tourDone = tourSeen;

  static const String themeKey = 'theme_mode';
  static const String tourKey = 'tour_done';

  final KeyValueStore? _store;

  AppThemeMode _themeMode = AppThemeMode.system;
  bool _tourDone;

  AppThemeMode get themeMode => _themeMode;

  /// True after the person finished or skipped the first-run guide.
  bool get tourDone => _tourDone;

  Future<void> load() async {
    final store = _store;
    if (store == null) return;
    try {
      final mode = await store.read(themeKey);
      for (final value in AppThemeMode.values) {
        if (value.name == mode) _themeMode = value;
      }
      _tourDone = (await store.read(tourKey)) == '1';
      notifyListeners();
    } catch (_) {
      // Unreadable data: keep the defaults.
    }
  }

  /// Whether the dark look is on, given what the phone itself is set to.
  bool isDark(Brightness phone) {
    switch (_themeMode) {
      case AppThemeMode.dark:
        return true;
      case AppThemeMode.light:
        return false;
      case AppThemeMode.system:
        return phone == Brightness.dark;
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      await _store?.write(themeKey, mode.name);
    } catch (_) {
      // Best effort.
    }
  }

  Future<void> markTourDone() async {
    if (_tourDone) return;
    _tourDone = true;
    notifyListeners();
    try {
      await _store?.write(tourKey, '1');
    } catch (_) {
      // Best effort.
    }
  }
}
