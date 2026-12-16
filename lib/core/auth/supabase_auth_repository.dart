import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';

/// The real backend. Used only when env.json is provided.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client, {String googleWebClientId = ''})
      : _webClientId = googleWebClientId {
    _client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedOut) _profileHandle = null;
    });
  }

  final SupabaseClient _client;
  final String _webClientId;
  final StreamController<void> _google = StreamController<void>.broadcast();
  bool _googleReady = false;

  /// The handle from the profiles table (a Google account has none in its
  /// sign up data).
  String? _profileHandle;

  @override
  bool get isSignedIn => _client.auth.currentSession != null;

  @override
  String? get email => _client.auth.currentUser?.email;

  @override
  String? get handle {
    if (_profileHandle != null) return _profileHandle;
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
      final result = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'handle': handle.trim().toLowerCase()},
      );
      // When the email already has an account, the server does not say so
      // (to protect privacy) but it returns a user with no identities.
      // Without this check the app would move on to the code screen and
      // the code would never come.
      final identities = result.user?.identities;
      if (identities != null && identities.isEmpty) {
        throw const AuthFailure(
          'This email already has an account. Log in instead.',
        );
      }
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
  Stream<void> get googleSignedIn => _google.stream;

  /// Native Google sign in: Android shows the list of Google accounts on
  /// the phone; the chosen one is signed in at once (no browser).
  @override
  Future<void> signInWithGoogle() async {
    if (_webClientId.isEmpty) {
      throw const AuthFailure('Google sign in is not set up in this build.');
    }
    try {
      final google = GoogleSignIn.instance;
      if (!_googleReady) {
        await google.initialize(serverClientId: _webClientId);
        _googleReady = true;
      }
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure('Google gave no sign in token. Try again.');
      }
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
      _google.add(null);
    } on GoogleSignInException catch (e) {
      // The person closed the list: nothing to show.
      if (e.code.name == 'canceled') return;
      throw AuthFailure('Google sign in failed (${e.code.name}). Try again.');
    } on AuthException {
      throw const AuthFailure('Google sign in failed. Try again.');
    }
  }

  @override
  Future<bool> needsHandle() async {
    try {
      final rows = await _client.rpc('my_handle') as List<dynamic>;
      if (rows.isEmpty) return false;
      final row = rows.first as Map<String, dynamic>;
      _profileHandle = row['handle'] as String?;
      return row['chosen'] == false;
    } catch (_) {
      // Migration 011 missing or no network: let the person in.
      return false;
    }
  }

  @override
  Future<void> chooseHandle(String handle) async {
    final value = handle.trim().toLowerCase();
    try {
      await _client.rpc('set_my_handle', params: {'h': value});
      _profileHandle = value;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AuthFailure('That handle is taken. Try another.');
      }
      if (e.code == '22023') {
        throw const AuthFailure('Use 3 to 20 letters, numbers, . or _');
      }
      throw const AuthFailure('Could not save the handle. Try again.');
    } catch (_) {
      throw const AuthFailure('Could not reach the server. Try again.');
    }
  }

  @override
  // "Log out everywhere": the global scope ends every session of this account.
  Future<void> logOut() async {
    await _client.auth.signOut(scope: SignOutScope.global);
    if (_googleReady) {
      // So the next "Continue with Google" shows the list again. We do not
      // wait for it: the person is already signed out of Enchat.
      unawaited(GoogleSignIn.instance.signOut().catchError((_) {}));
    }
  }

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
