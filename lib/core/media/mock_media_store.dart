import 'dart:typed_data';

import '../chat/chat_repository.dart';
import 'media_ref.dart';
import 'media_store.dart';

/// Demo and tests: files live in memory and are NOT encrypted.
class MockMediaStore implements MediaStore {
  MockMediaStore({this.delay = Duration.zero});

  final Duration delay;
  final Map<String, Uint8List> _files = {};
  int _next = 1;

  /// How many files are kept (for tests).
  int get count => _files.length;

  @override
  Future<MediaRef> upload({
    required String conversationId,
    required MediaKind kind,
    required Uint8List bytes,
    int? width,
    int? height,
    int? durationMs,
  }) async {
    await Future<void>.delayed(delay);
    if (bytes.isEmpty) throw const ChatFailure('That file is empty.');
    if (bytes.length > MediaRef.maxBytes) {
      throw const ChatFailure('That file is too big. The limit is 4 MB.');
    }
    final path = 'demo/${_next++}.bin';
    _files[path] = bytes;
    return MediaRef(
      kind: kind,
      path: path,
      key: 'demo',
      size: bytes.length,
      width: width,
      height: height,
      durationMs: durationMs,
    );
  }

  @override
  Future<Uint8List> download(MediaRef ref) async {
    await Future<void>.delayed(delay);
    final bytes = _files[ref.path];
    if (bytes == null) {
      throw const ChatFailure('This file is no longer available.');
    }
    return bytes;
  }

  @override
  Future<void> remove(List<MediaRef> refs) async {
    for (final ref in refs) {
      _files.remove(ref.path);
    }
  }

  @override
  void clearCache() {}
}
