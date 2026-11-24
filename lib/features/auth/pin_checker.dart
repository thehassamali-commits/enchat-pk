/// Decides whether a PIN is right.
abstract class PinChecker {
  Future<bool> check(String pin);
}

/// TEMPORARY, for building the screen only.
/// The demo PIN is 1234. Hassam replaces this with a checker that keeps a
/// hashed PIN in the phone's secure storage when the app lock is built
/// (SEC-14). A PIN written in the source code is never allowed in the
/// final app.
class DemoPinChecker implements PinChecker {
  const DemoPinChecker();

  @override
  Future<bool> check(String pin) async => pin == '1234';
}
