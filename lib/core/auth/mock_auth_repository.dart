import 'auth_repository.dart';

/// A fake backend for building screens and for tests.
/// Taken handles: hassam, abdullah, fawad, admin.
/// To test a failed log in, use the password  wrongpassword1
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({this.delay = const Duration(milliseconds: 600)});

  final Duration delay;
  bool _signedIn = false;

  static const Set<String> _takenHandles = {
    'hassam',
    'abdullah',
    'fawad',
    'admin',
  };

  @override
  bool get isSignedIn => _signedIn;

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
  }

  @override
  Future<void> logOut() async {
    _signedIn = false;
  }
}
