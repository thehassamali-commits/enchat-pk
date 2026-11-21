import 'package:enchat_pk/core/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('email', () {
    test('accepts a normal email', () {
      expect(Validators.email('hassam@example.com'), isNull);
    });
    test('rejects empty and malformed emails', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('no-at-sign'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
    });
  });

  group('password', () {
    test('accepts 10+ characters with letters and a number', () {
      expect(Validators.password('abcdefghi1'), isNull);
    });
    test('rejects short, letters-only and numbers-only passwords', () {
      expect(Validators.password('abc123'), isNotNull);
      expect(Validators.password('abcdefghijkl'), isNotNull);
      expect(Validators.password('1234567890'), isNotNull);
    });
    test('rejects a password longer than 72 characters', () {
      expect(Validators.password('a1${'x' * 80}'), isNotNull);
    });
  });

  group('handle', () {
    test('accepts small letters, numbers, dot and underscore', () {
      expect(Validators.handle('hassam.ali_1'), isNull);
      expect(Validators.handle('Hassam'), isNull); // made small before saving
    });
    test('rejects too short, too long and bad characters', () {
      expect(Validators.handle('ab'), isNotNull);
      expect(Validators.handle('a' * 21), isNotNull);
      expect(Validators.handle('has sam'), isNotNull);
      expect(Validators.handle('has@sam'), isNotNull);
    });
  });
}
