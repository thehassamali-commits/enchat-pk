import 'dart:math';

import 'package:enchat_pk/core/connect/connect_payload.dart';
import 'package:enchat_pk/core/connect/connect_repository.dart';
import 'package:enchat_pk/core/connect/mock_connect_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConnectPayload', () {
    test('encode then parse gives the same code', () {
      expect(ConnectPayload.parse(ConnectPayload.encode('3F9A0C27B1')), '3F9A0C27B1');
    });

    test('a typed code may be lower case with spaces around', () {
      expect(ConnectPayload.parse('  3f9a0c27b1 '), '3F9A0C27B1');
    });

    test('the code as shown on screen (with a space) works', () {
      expect(ConnectPayload.parse('3F9A0 C27B1'), '3F9A0C27B1');
    });

    test('anything else is rejected', () {
      expect(ConnectPayload.parse(''), isNull);
      expect(ConnectPayload.parse('https://evil.example/x'), isNull);
      expect(ConnectPayload.parse('3F9A0C27B'), isNull); // too short
      expect(ConnectPayload.parse('3F9A0C27B1FF'), isNull); // too long
      expect(ConnectPayload.parse('ZZZZZZZZZZ'), isNull); // not hex
    });
  });

  group('MockConnectRepository', () {
    MockConnectRepository repo() => MockConnectRepository(
          delay: Duration.zero,
          random: Random(1),
          clock: () => DateTime(2026, 11, 27, 12),
        );

    test('makes a valid code that lasts 5 minutes', () async {
      final made = await repo().createCode();
      expect(ConnectPayload.parse(made.code), made.code);
      expect(made.expiresAt, DateTime(2026, 11, 27, 12, 5));
      expect(made.isExpiredAt(DateTime(2026, 11, 27, 12, 4, 59)), isFalse);
      expect(made.isExpiredAt(DateTime(2026, 11, 27, 12, 5)), isTrue);
    });

    test('your own code is refused', () async {
      final r = repo();
      final made = await r.createCode();
      expect(r.redeem(made.code), throwsA(isA<ConnectFailure>()));
    });

    test('a code that is not an enchat code is refused', () async {
      expect(repo().redeem('hello'), throwsA(isA<ConnectFailure>()));
    });

    test('someone else\'s valid code works', () async {
      expect(await repo().redeem('AAAAAAAAAA'), isNotEmpty);
    });
  });
}
