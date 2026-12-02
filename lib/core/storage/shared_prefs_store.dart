import 'package:shared_preferences/shared_preferences.dart';

import 'key_value_store.dart';

/// The real [KeyValueStore]: values stay on the phone after the app closes.
class SharedPrefsKeyValueStore implements KeyValueStore {
  SharedPrefsKeyValueStore(this._prefs);

  final SharedPreferences _prefs;

  /// Opens the phone's storage. Call once, in main().
  static Future<SharedPrefsKeyValueStore> open() async =>
      SharedPrefsKeyValueStore(await SharedPreferences.getInstance());

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  @override
  Future<void> removeWithPrefix(String prefix) async {
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith(prefix)) await _prefs.remove(key);
    }
  }
}
