/// What is written inside the QR picture, and how to read it back.
///
/// The QR holds `enchat:connect:` + the code. A person can also type just the
/// code. Anything else (a web link, a random QR) is rejected here, before it
/// ever reaches the server.
class ConnectPayload {
  const ConnectPayload._();

  static const String prefix = 'enchat:connect:';
  static final RegExp _shape = RegExp(r'^[0-9A-F]{10}$');

  static String encode(String code) => '$prefix$code';

  /// Returns the clean code, or null if [text] is not an enchat code.
  static String? parse(String text) {
    // Spaces are ignored, so "3F9A0 C27B1" (as shown on screen) works.
    var t = text.replaceAll(RegExp(r'\s'), '').toUpperCase();
    final p = prefix.toUpperCase();
    if (t.startsWith(p)) t = t.substring(p.length);
    return _shape.hasMatch(t) ? t : null;
  }
}
