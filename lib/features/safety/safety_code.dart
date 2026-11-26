/// A demo "safety code" for two people: 60 digits in 12 groups of 5.
///
/// The idea: both phones show the SAME code, and the two friends compare it
/// in person. If an attacker sat between them, the codes would differ.
///
/// This version only mixes the two handles, so it proves nothing yet. In
/// chunk 4 it becomes a fingerprint of the real encryption keys.
class SafetyCode {
  const SafetyCode(this.digits);

  /// Exactly 60 digits.
  final String digits;

  /// 12 groups of 5 digits, easy to read aloud.
  List<String> get groups => [
        for (var i = 0; i < digits.length; i += 5) digits.substring(i, i + 5),
      ];

  /// The code for two handles. The order does not matter, so both phones get
  /// the same result.
  factory SafetyCode.between(String a, String b) {
    final pair = [a.trim().toLowerCase(), b.trim().toLowerCase()]..sort();
    var state = _fnv1a('${pair[0]}|${pair[1]}');
    final out = StringBuffer();
    for (var i = 0; i < 60; i++) {
      // A simple, repeatable number generator (not secure on purpose: demo).
      state = (state * 1103515245 + 12345) & 0x7fffffff;
      out.write((state >> 16) % 10);
    }
    return SafetyCode(out.toString());
  }
}

/// A small, well-known way to turn text into one number (32-bit FNV-1a).
int _fnv1a(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}
