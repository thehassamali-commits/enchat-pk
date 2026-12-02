/// A problem we can show to the user in plain words.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The only thing screens know about sign in. Screens never talk to
/// Supabase directly: they talk to this, so we can swap the fake (mock)
/// version for the real one without touching any screen.
abstract class AuthRepository {
  bool get isSignedIn;

  /// The signed-in person's email, or null.
  String? get email;

  /// The signed-in person's handle (without @), or null.
  String? get handle;

  Future<bool> handleAvailable(String handle);

  Future<void> signUp({
    required String email,
    required String password,
    required String handle,
  });

  Future<void> logIn({required String email, required String password});

  Future<void> logOut();
}
