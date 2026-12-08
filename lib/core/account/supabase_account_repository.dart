import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../avatar_url.dart';
import 'account_repository.dart';

/// Real profile picture and account deletion (migrations 008 and 009).
class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this._client);

  final SupabaseClient _client;

  static const String _bucket = 'avatars';

  /// The bucket accepts up to 1 MB; stay a little under.
  static const int maxBytes = 900 * 1024;

  String? get _me => _client.auth.currentUser?.id;

  @override
  Future<String?> avatarUrl() async {
    try {
      final path = await _client.rpc('my_avatar') as String?;
      return avatarUrlFor(path);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> uploadAvatar(Uint8List bytes) async {
    final me = _me;
    if (me == null) throw const AccountFailure('Log in first.');
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const AccountFailure('That picture is too big. Choose another.');
    }
    final path = '$me/avatar-${DateTime.now().millisecondsSinceEpoch}.jpg';
    try {
      final old = await _client.rpc('my_avatar') as String?;
      await _client.storage.from(_bucket).uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      await _client.rpc('set_my_avatar', params: {'p_path': path});
      if (old != null) {
        try {
          await _client.storage.from(_bucket).remove([old]);
        } catch (_) {
          // An old file that stays is harmless.
        }
      }
      return avatarUrlFor(path);
    } catch (_) {
      throw const AccountFailure(
        'Could not upload the picture. Check your internet and try again.',
      );
    }
  }

  @override
  Future<void> removeAvatar() async {
    try {
      final old = await _client.rpc('my_avatar') as String?;
      await _client.rpc('set_my_avatar', params: {'p_path': null});
      if (old != null) {
        try {
          await _client.storage.from(_bucket).remove([old]);
        } catch (_) {}
      }
    } catch (_) {
      throw const AccountFailure(
        'Could not remove the picture. Check your internet and try again.',
      );
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      // The picture file first: the database may not delete storage files.
      final old = await _client.rpc('my_avatar') as String?;
      if (old != null) {
        try {
          await _client.storage.from(_bucket).remove([old]);
        } catch (_) {}
      }
      await _client.rpc('delete_my_account');
    } catch (_) {
      throw const AccountFailure(
        'Could not delete the account. Check your internet and try again.',
      );
    }
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // The account is gone already; the phone forgets the login either way.
    }
  }
}
