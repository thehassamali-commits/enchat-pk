/// Where the phone keeps its secrets (private key seed, PIN hashes).
/// They must never leave the phone.
abstract class KeyStore {
  Future<List<int>?> read(String name);
  Future<void> write(String name, List<int> bytes);

  /// Removes every entry whose name starts with [prefix].
  Future<void> deleteWithPrefix(String prefix);
}

/// Memory only. Used in tests.
class MemoryKeyStore implements KeyStore {
  final Map<String, List<int>> _data = {};

  @override
  Future<List<int>?> read(String name) async => _data[name];

  @override
  Future<void> write(String name, List<int> bytes) async {
    _data[name] = List<int>.of(bytes);
  }

  @override
  Future<void> deleteWithPrefix(String prefix) async {
    _data.removeWhere((key, _) => key.startsWith(prefix));
  }
}
