import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../chat/chat_repository.dart';
import '../crypto/message_crypto.dart' show DecryptFailure;
import 'media_crypto.dart';
import 'media_ref.dart';
import 'media_store.dart';

/// Attachments in a PRIVATE Supabase Storage bucket (migration 012).
///
/// The phone scrambles the file before it leaves ([MediaCrypto]); the bucket
/// only ever holds scrambled bytes. Storage policies let only the two people
/// of the chat read a file, and only its sender upload it. Owner: Hassam.
class SupabaseMediaStore implements MediaStore {
  SupabaseMediaStore(
    this._client, {
    required this._currentUserId,
    MediaCrypto? crypto,
  })  : _crypto = crypto ?? MediaCrypto();

  static const String bucket = 'chat-media';

  /// How many unscrambled files are kept in memory so scrolling does not
  /// download them again. Memory only: never written to the phone's storage.
  static const int _cacheLimit = 24;

  final SupabaseClient _client;
  final String? Function() _currentUserId;
  final MediaCrypto _crypto;
  final LinkedHashMap<String, Uint8List> _cache = LinkedHashMap();
  final Random _random = Random.secure();

  String _randomName() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  @override
  Future<MediaRef> upload({
    required String conversationId,
    required MediaKind kind,
    required Uint8List bytes,
    int? width,
    int? height,
    int? durationMs,
  }) async {
    final me = _currentUserId();
    if (me == null) throw const ChatFailure('Sign in first.');
    if (bytes.isEmpty) throw const ChatFailure('That file is empty.');
    if (bytes.length > MediaRef.maxBytes) {
      throw const ChatFailure('That file is too big. The limit is 4 MB.');
    }
    final path = '$conversationId/$me/${_randomName()}.bin';
    final sealed = await _crypto.encrypt(bytes, path);
    try {
      await _client.storage.from(bucket).uploadBinary(
            path,
            sealed.blob,
            fileOptions: const FileOptions(
              contentType: 'application/octet-stream',
              upsert: false,
            ),
          );
    } on StorageException catch (e) {
      throw ChatFailure(_uploadMessage(e));
    } catch (_) {
      throw const ChatFailure(
        'Could not upload. Check your internet and try again.',
      );
    }
    return MediaRef(
      kind: kind,
      path: path,
      key: sealed.key,
      size: bytes.length,
      width: width,
      height: height,
      durationMs: durationMs,
    );
  }

  /// A server answer is not "no internet": say what the server said, so a
  /// missing migration or policy can be found quickly.
  String _uploadMessage(StorageException e) {
    final text = e.message.toLowerCase();
    if (text.contains('bucket not found')) {
      return 'Could not upload: the storage is not set up yet '
          '(run migration 012 in Supabase).';
    }
    if (text.contains('row-level security') || text.contains('unauthorized')) {
      return 'Could not upload: the server refused it (check migration 012).';
    }
    if (text.contains('exceeded') || text.contains('too large')) {
      return 'That file is too big. The limit is 4 MB.';
    }
    return 'Could not upload. The server said: ${e.message}';
  }

  @override
  Future<Uint8List> download(MediaRef ref) async {
    final cached = _cache.remove(ref.path);
    if (cached != null) {
      _cache[ref.path] = cached; // most recently used goes last
      return cached;
    }
    final Uint8List blob;
    try {
      blob = await _client.storage.from(bucket).download(ref.path);
    } on StorageException catch (e) {
      if (e.statusCode == '404' || e.message.toLowerCase().contains('not found')) {
        throw const ChatFailure('This file is no longer available.');
      }
      throw ChatFailure('Could not load the file. The server said: ${e.message}');
    } catch (_) {
      throw const ChatFailure(
        'Could not load the file. Check your internet and try again.',
      );
    }
    final Uint8List clear;
    try {
      clear = await _crypto.decrypt(blob, ref.key, ref.path);
    } on DecryptFailure {
      throw const ChatFailure('This file could not be decrypted.');
    }
    _cache[ref.path] = clear;
    while (_cache.length > _cacheLimit) {
      _cache.remove(_cache.keys.first);
    }
    return clear;
  }

  @override
  Future<void> remove(List<MediaRef> refs) async {
    if (refs.isEmpty) return;
    for (final ref in refs) {
      _cache.remove(ref.path);
    }
    try {
      await _client.storage
          .from(bucket)
          .remove([for (final ref in refs) ref.path]);
    } catch (_) {
      // Best effort. Without the message the key is gone, so the stored file
      // can no longer be unscrambled by anyone.
    }
  }

  @override
  void clearCache() => _cache.clear();
}
