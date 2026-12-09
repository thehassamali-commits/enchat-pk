import '../crypto/key_store.dart';
import '../storage/key_value_store.dart';

/// Erases what makes chats readable on THIS phone, then signs out.
///
/// Used by the panic PIN and by "Erase all chats on this phone". After it:
///  * the private encryption key is gone, so old messages can never be read
///    again on this phone;
///  * remembered friend keys and Verified marks are gone;
///  * the person is signed out and sees an empty app.
/// The PIN itself stays, so the owner can still unlock the app.
///
/// Honest limit: the encrypted messages still sit on the server. Without the
/// private key nobody can read them, but they are not deleted from there.
class PanicWiper {
  PanicWiper({
    required this._secrets,
    required this._store,
    required this._signOut,
    this._clearVerified,
    this._forgetKeys,
    this._forgetPush,
  });

  final KeyStore _secrets;
  final KeyValueStore _store;
  final Future<void> Function() _signOut;
  final Future<void> Function()? _clearVerified;
  final void Function()? _forgetKeys;

  /// Stops notifications for this account on this phone.
  final Future<void> Function()? _forgetPush;

  Future<void> wipe() async {
    // Each step is tried even if an earlier one failed.
    Future<void> attempt(Future<void> Function() step) async {
      try {
        await step();
      } catch (_) {}
    }

    await attempt(() => _secrets.deleteWithPrefix('identity_seed_'));
    await attempt(() => _store.removeWithPrefix('peer_pin_'));
    await attempt(() async => _clearVerified == null
        ? _store.remove('verified_contacts')
        : _clearVerified());
    _forgetKeys?.call();
    final forgetPush = _forgetPush;
    if (forgetPush != null) await attempt(forgetPush);
    await attempt(_signOut);
  }
}
