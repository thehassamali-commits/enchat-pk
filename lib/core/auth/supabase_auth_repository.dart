import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';

/// The real backend. Used only when env.json is provided.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  bool get isSignedIn => _client.auth.currentSession != null;

  @override
  String? get email => _client.auth.currentUser?.email;

  @override
  String? get handle {
    final value = _client.auth.currentUser?.userMetadata?['handle'];
    return value is String ? value : null;
  }

  @override
  Future<bool> handleAvailable(String handle) async {
    try {
      final result = await _client.rpc(
        'handle_available',
        params: {'h': handle.trim().toLowerCase()},
      );
      return result == true;
    } on PostgrestException {
      throw const AuthFailure('Could not check the handle. Try again.');
    }
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String handle,
  }) async {
    try {
      await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'handle': handle.trim().toLowerCase()},
      );
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    }
  }

  @override
  Future<void> logIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('not confirmed')) {
        throw const EmailNotConfirmedFailure();
      }
      throw AuthFailure(_friendly(e));
    }
  }

  @override
  Future<void> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    try {
      await _client.auth.verifyOTP(
        email: email.trim(),
        token: code.trim(),
        type: OtpType.signup,
      );
    } on AuthException catch (e) {
      final text = e.message.toLowerCase();
      if (text.contains('rate limit') || text.contains('security purposes')) {
        throw const AuthFailure('Too many tries. Wait a little and try again.');
      }
      throw const AuthFailure('That code is wrong or expired. Try again.');
    }
  }

  @override
  Future<void> resendEmailCode(String email) async {
    try {
      await _client.auth.resend(type: OtpType.signup, email: email.trim());
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    }
  }

  @override
  // "Log out everywhere": the global scope ends every session of this account.
  Future<void> logOut() => _client.auth.signOut(scope: SignOutScope.global);

  /// Short, safe messages. We never show raw server text to the user.
  String _friendly(AuthException e) {
    final text = e.message.toLowerCase();
    if (text.contains('already registered')) {
      return 'That email is already used';
    }
    if (text.contains('invalid login')) return 'Wrong email or password';
    if (text.contains('rate limit') || text.contains('security purposes')) {
      return 'Too many tries. Wait a little and try again.';
    }
    return 'Something went wrong. Try again.';
  }
}
