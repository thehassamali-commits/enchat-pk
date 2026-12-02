import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/chat/mock_chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  MockChatRepository repo() => MockChatRepository(delay: Duration.zero);

  test('a "read once" message comes without text and can be opened once',
      () async {
    final r = repo();
    final list = await r.messages('c3');
    final message = list.single;
    expect(message.needsOpen, isTrue);
    expect(message.text, '');

    expect(await r.open(message), 'Read it once, then it is gone.');

    final after = (await r.messages('c3')).single;
    expect(after.gone, isTrue);
    expect(after.text, '');
    expect(r.open(after), throwsA(isA<ChatFailure>()));
  });

  test('normal messages come with their text', () async {
    final list = await repo().messages('c2');
    expect(list.single.needsOpen, isFalse);
    expect(list.single.text, 'Ok, deal.');
  });
}
