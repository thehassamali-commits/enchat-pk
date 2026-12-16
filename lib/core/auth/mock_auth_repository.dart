import 'dart:async';

import 'auth_repository.dart';

/// A fake backend for building screens and for tests.
/// Taken handles: hassam, abdullah, fawad, admin.
/// Taken email: taken@example.com
/// To test a failed log in, use the password  wrongpassword1
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    this.delay = const Duration(milliseconds: 600),
    this.requireEmailCode = false,
  });

  final Duration delay;

  /// When true, sign up does not sign in: the person must type the code
  /// 123456 on the verify screen first (like the real server with
  /// "Confirm email" turned on).
  final bool requireEmailCode;
  String? _pendingEmail;
  String? _pendingHandle;
  bool _signedIn = false;
  String? _email;
  String? _handle;
  bool _needsHandle = false;
  final StreamController<void> _google = StreamController<void>.broadcast();

  /// Emails that already have an account (for tests): taken@example.com
  static const Set<String> _takenEmails = {'taken@example.com'};

  static const Set<String> _takenHandles = {
    'hassam',
    'abdullah',
    'fawad',
    'admin',
  };

  @override
  bool get isSignedIn => _signedIn;

  @override
  String? get email => _signedIn ? _email : null;

  @override
  String? get handle => _signedIn ? _handle : null;

  @override
  Future<bool> handleAvailable(String handle) async {
    await Future<void>.delayed(delay);
    return !_takenHandles.contains(handle.trim().toLowerCase());
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String handle,
  }) async {
    await Future<void>.delayed(delay);
    if (_takenEmails.contains(email.trim().toLowerCase())) {
      throw const AuthFailure(
        'This email already has an account. Log in instead.',
      );
    }
    if (requireEmailCode) {
      _pendingEmail = email.trim();
      _pendingHandle = handle.trim().toLowerCase();
      return;
    }
    _signedIn = true;
    _email = email.trim();
    _handle = handle.trim().toLowerCase();
  }

  @override
  Future<void> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    await Future<void>.delayed(delay);
    if (code.trim() != '123456') {
      throw const AuthFailure('That code is wrong or expired. Try again.');
    }
    _signedIn = true;
    _email = _pendingEmail ?? email.trim();
    _handle = _pendingHandle ?? email.split('@').first.toLowerCase();
  }

  @override
  Future<void> resendEmailCode(String email) async {
    await Future<void>.delayed(delay);
  }

  @override
  Future<void> logIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(delay);
    if (password == 'wrongpassword1') {
      throw const AuthFailure('Wrong email or password');
    }
    _signedIn = true;
    _email = email.trim();
    _handle ??= email.split('@').first.toLowerCase();
  }

  @override
  Stream<void> get googleSignedIn => _google.stream;

  @override
  Future<void> signInWithGoogle() async {
    await Future<void>.delayed(delay);
    _signedIn = true;
    _email = 'google.user@gmail.com';
    _handle = 'user3fa9c1d2';
    _needsHandle = true;
    _google.add(null);
  }

  @override
  Future<bool> needsHandle() async => _signedIn && _needsHandle;

  @override
  Future<void> chooseHandle(String handle) async {
    await Future<void>.delayed(delay);
    final value = handle.trim().toLowerCase();
    if (_takenHandles.contains(value)) {
      throw const AuthFailure('That handle is taken. Try another.');
    }
    _handle = value;
    _needsHandle = false;
  }

  @override
  Future<void> logOut() async {
    _needsHandle = false;
    _signedIn = false;
    _email = null;
    _handle = null;
  }
}
