import 'package:enchat_pk/core/models/message_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a new rule set is the default and has no labels', () {
    const rules = MessageRules();
    expect(rules.isDefault, isTrue);
    expect(rules.labels, isEmpty);
    expect(rules.summary, contains('normal message'));
  });

  test('copyWith changes one thing and keeps the rest', () {
    const rules = MessageRules(openLimit: 3);
    final changed = rules.copyWith(disappearAfterReading: true);
    expect(changed.disappearAfterReading, isTrue);
    expect(changed.openLimit, 3);
    expect(changed.isDefault, isFalse);
  });

  test('copyWith can clear the open limit and the sealed time', () {
    final rules = MessageRules(openLimit: 3, sealedUntil: DateTime(2026, 11, 25));
    final cleared = rules.copyWith(clearOpenLimit: true, clearSealedUntil: true);
    expect(cleared.openLimit, isNull);
    expect(cleared.sealedUntil, isNull);
    expect(cleared.isDefault, isTrue);
  });

  test('labels and summary use plain words', () {
    final rules = MessageRules(
      disappearAfterReading: true,
      openLimit: 2,
      sealedUntil: DateTime(2026, 11, 25, 21, 0),
    );
    expect(rules.labels, [
      'Sealed until 25 Nov, 21:00',
      'Opens 2 times',
      'Disappears after reading',
    ]);
    expect(rules.summary, contains('25 Nov, 21:00'));
    expect(rules.summary, contains('only 2 times'));
    expect(rules.summary, contains('disappears after it is read'));
  });

  test('an open limit of one says once', () {
    const rules = MessageRules(openLimit: 1);
    expect(rules.labels, ['Opens once']);
    expect(rules.summary, contains('only once'));
  });

  test('rules with the same choices are equal', () {
    const a = MessageRules(openLimit: 2, disappearAfterReading: true);
    const b = MessageRules(openLimit: 2, disappearAfterReading: true);
    const c = MessageRules(openLimit: 3, disappearAfterReading: true);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a == c, isFalse);
  });
}
