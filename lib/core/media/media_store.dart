import 'dart:typed_data';

import 'media_ref.dart';

/// Keeps scrambled attachments somewhere (Supabase Storage, or memory in the
/// demo). Screens only know this interface. Owner: Hassam.
///
/// Every method throws `ChatFailure` with a message in plain words.
abstract class MediaStore {
  /// Scrambles [bytes] with a new key, uploads them, and returns the
  /// reference that must go inside the message.
  Future<MediaRef> upload({
    required String conversationId,
    required MediaKind kind,
    required Uint8List bytes,
    int? width,
    int? height,
    int? durationMs,
  });

  /// Downloads and unscrambles one file.
  Future<Uint8List> download(MediaRef ref);

  /// Best effort: removes the stored files (after "delete for everyone").
  /// Without the message the key is gone anyway, so they stay unreadable.
  Future<void> remove(List<MediaRef> refs);

  /// Forgets every file kept in memory (panic wipe, log out).
  void clearCache();
}
