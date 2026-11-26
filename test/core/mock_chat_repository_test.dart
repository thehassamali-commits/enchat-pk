import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/chat/mock_chat_repository.dart';
import 'package:enchat_pk/core/models/message_rules.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _noon = DateTime(2026, 11, 25, 12);

MockChatRepository _repo({bool empty = false}) => MockChatRepository(
      delay: Duration.zero,
      empty: empty,
      clock: () => _noon,
    );

void main() {
  test('chats come newest first', () async {
    final list = await _repo().conversations();
    expect(list, isNotEmpty);
    for (var i = 1; i < list.length; i++) {
      expect(list[i - 1].lastActivity.isBefore(list[i].lastActivity), isFalse);
    }
  });

  test('empty mode has no chats', () async {
    expect(await _repo(empty: true).conversations(), isEmpty);
  });

  test('sending adds the message and moves the chat to the top', () async {
    final repo = _repo();
    final target = (await repo.conversations()).last;

    final sent = await repo.send(
      target.id,
      '  hello there  ',
      const MessageRules(openLimit: 1),
    );
    expect(sent.fromMe, isTrue);
    expect(sent.text, 'hello there');
    expect(sent.rules.openLimit, 1);

    final messages = await repo.messages(target.id);
    expect(messages.last.text, 'hello there');

    final after = await repo.conversations();
    expect(after.first.id, target.id);
    expect(after.first.lastMessage, 'hello there');
  });

  test('an empty message is refused', () async {
    final repo = _repo();
    expect(
      () => repo.send('c1', '   ', const MessageRules()),
      throwsA(isA<ChatFailure>()),
    );
  });

  test('an unknown chat is refused', () async {
    final repo = _repo();
    expect(
      () => repo.send('nope', 'hi', const MessageRules()),
      throwsA(isA<ChatFailure>()),
    );
  });

  test('a sealed message from a friend is locked until its time', () async {
    final repo = _repo();
    final messages = await repo.messages('c1');
    final sealed = messages.firstWhere((m) => m.id == 'm-c');
    expect(sealed.isLockedFor(_noon), isTrue);
    expect(sealed.isLockedFor(_noon.add(const Duration(hours: 4))), isFalse);
  });

  test('my own sealed message is never locked for me', () async {
    final repo = _repo();
    final sent = await repo.send(
      'c1',
      'for later',
      MessageRules(sealedUntil: _noon.add(const Duration(days: 1))),
    );
    expect(sent.isLockedFor(_noon), isFalse);
  });
}
