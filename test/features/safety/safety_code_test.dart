import 'package:enchat_pk/features/safety/safety_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a code has 60 digits in 12 groups of 5', () {
    final code = SafetyCode.between('ali', 'bob');
    expect(code.digits.length, 60);
    expect(RegExp(r'^\d{60}$').hasMatch(code.digits), isTrue);
    expect(code.groups.length, 12);
    expect(code.groups.every((g) => g.length == 5), isTrue);
  });

  test('both phones get the same code, whoever is first', () {
    expect(
      SafetyCode.between('ali', 'bob').digits,
      SafetyCode.between('bob', 'ali').digits,
    );
  });

  test('capital letters and spaces make no difference', () {
    expect(
      SafetyCode.between('Ali', ' BOB ').digits,
      SafetyCode.between('ali', 'bob').digits,
    );
  });

  test('different pairs get different codes', () {
    expect(
      SafetyCode.between('ali', 'bob').digits,
      isNot(SafetyCode.between('ali', 'sara').digits),
    );
  });
}
