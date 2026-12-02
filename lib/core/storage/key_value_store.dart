/// A tiny place to keep small text values on the phone.
///
/// The app only knows this interface. Today it is backed by the phone's
/// shared preferences; tests use [MemoryKeyValueStore].
///
/// SECURITY: this is for NON-secret things (switch positions, a list of
/// verified handles). Secret keys never go here. In chunk 4 they go to the
/// phone's secure storage instead.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);

  /// Removes every value whose key starts with [prefix].
  Future<void> removeWithPrefix(String prefix);
}

/// Keeps values in memory only. Used in tests and in demo mode.
class MemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }

  @override
  Future<void> removeWithPrefix(String prefix) async {
    _data.removeWhere((key, _) => key.startsWith(prefix));
  }
}
