/// Input checks used by the forms. Each returns null when the value is fine,
/// or a short message for the user when it is not.
/// The server repeats these checks (SEC-10): never trust the app alone.
class Validators {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _handle = RegExp(r'^[a-z0-9_.]{3,20}$');
  static final RegExp _letter = RegExp(r'[A-Za-z]');
  static final RegExp _digit = RegExp(r'\d');

  static String? email(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter your email';
    if (text.length > 254 || !_email.hasMatch(text)) {
      return 'Enter a valid email';
    }
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.length < 10) return 'Use at least 10 characters';
    if (text.length > 72) return 'Use 72 characters or fewer';
    if (!_letter.hasMatch(text) || !_digit.hasMatch(text)) {
      return 'Use letters and at least one number';
    }
    return null;
  }

  /// For the log in form we only check that something was typed.
  static String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Enter your password';
    return null;
  }

  static String? handle(String? value) {
    final text = (value ?? '').trim().toLowerCase();
    if (text.isEmpty) return 'Choose a handle';
    if (!_handle.hasMatch(text)) {
      return '3 to 20 characters: letters, numbers, . or _';
    }
    return null;
  }
}
