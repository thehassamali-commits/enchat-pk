import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// 64 bytes that depend on BOTH public keys, in the same way on both phones
/// (the two keys are put in order first). The Safety code screen turns these
/// bytes into 12 groups of 5 digits for two friends to compare.
///
/// If somebody swapped a key in the middle, the two phones would show
/// different numbers.
Future<List<int>> pairDigest(List<int> keyA, List<int> keyB) async {
  final first = _compare(keyA, keyB) <= 0 ? keyA : keyB;
  final second = identical(first, keyA) ? keyB : keyA;
  final sha = Sha256();
  final one = await sha.hash([
    ...utf8.encode('enchat.pk safety 1'),
    ...first,
    ...second,
  ]);
  final two = await sha.hash([
    ...utf8.encode('enchat.pk safety 2'),
    ...first,
    ...second,
  ]);
  return [...one.bytes, ...two.bytes];
}

int _compare(List<int> a, List<int> b) {
  final shortest = min(a.length, b.length);
  for (var i = 0; i < shortest; i++) {
    if (a[i] != b[i]) return a[i] - b[i];
  }
  return a.length - b.length;
}
