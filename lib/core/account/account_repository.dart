import 'dart:typed_data';

/// A problem the screen can show in plain words.
class AccountFailure implements Exception {
  const AccountFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// My own account: profile picture and deleting the account.
abstract class AccountRepository {
  /// The web address of my picture, or null if I have none.
  Future<String?> avatarUrl();

  /// Uploads a new picture (a small JPEG). Returns its web address.
  Future<String?> uploadAvatar(Uint8List bytes);

  Future<void> removeAvatar();

  /// Deletes my account, my chats and all my messages for good.
  Future<void> deleteAccount();
}

/// Lets the person choose a picture from the phone. A fake one is used in
/// tests, so no gallery is needed.
abstract class PhotoPicker {
  /// A picture shrunk to about 512 pixels, or null if nothing was chosen.
  Future<Uint8List?> pick();
}
