/// A problem we can show to the user in plain words.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Raised when someone logs in before typing the code that was emailed to them.
class EmailNotConfirmedFailure extends AuthFailure {
  const EmailNotConfirmedFailure()
      : super('Confirm your email first. Enter the code we sent you.');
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

  /// Finishes sign up with the code from the email. Signs the person in.
  Future<void> verifyEmailCode({required String email, required String code});

  /// Sends a new code to the same email.
  Future<void> resendEmailCode(String email);

  Future<void> logOut();

  /// Opens the Google sign in. The person comes back to the app through a
  /// link; [googleSignedIn] then fires.
  Future<void> signInWithGoogle();

  /// Fires when a Google sign in has finished and the person is signed in.
  Stream<void> get googleSignedIn;

  /// True when this account came from Google and still has a temporary handle.
  Future<bool> needsHandle();

  /// Saves the handle the person picked (only once per account).
  Future<void> chooseHandle(String handle);
}
