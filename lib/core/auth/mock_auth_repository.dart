import 'auth_repository.dart';

/// A fake backend for building screens and for tests.
/// Taken handles: hassam, abdullah, fawad, admin.
/// To test a failed log in, use the password  wrongpassword1
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({this.delay = const Duration(milliseconds: 600)});

  final Duration delay;
  bool _signedIn = false;
  String? _email;
  String? _handle;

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
    _signedIn = true;
    _email = email.trim();
    _handle = handle.trim().toLowerCase();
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
  Future<void> logOut() async {
    _signedIn = false;
    _email = null;
    _handle = null;
  }
}
