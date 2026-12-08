import 'package:enchat_pk/core/models/message_payload.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a plain message is stored as just its words', () {
    expect(MessagePayload.encode('hello', null), 'hello');
    final back = MessagePayload.decode('hello');
    expect(back.text, 'hello');
    expect(back.reply, isNull);
  });

  test('a reply keeps its words and the quote', () {
    const reply = ReplyRef(id: 'm1', snippet: 'Did you reach?', byAuthor: true);
    final raw = MessagePayload.encode('Yes, home now 🙂', reply);
    final back = MessagePayload.decode(raw);
    expect(back.text, 'Yes, home now 🙂');
    expect(back.reply?.id, 'm1');
    expect(back.reply?.snippet, 'Did you reach?');
    expect(back.reply?.byAuthor, isTrue);
  });

  test('damaged data never crashes, it shows as plain text', () {
    final back = MessagePayload.decode('\u0001{not json');
    expect(back.text, '{not json');
    expect(back.reply, isNull);
  });

  test('long quotes are shortened on one line', () {
    final long = 'word ' * 60;
    final s = ReplyRef.shorten(long);
    expect(s.length, lessThanOrEqualTo(ReplyRef.maxSnippet + 3));
    expect(s.endsWith('...'), isTrue);
    expect(ReplyRef.shorten('a\n\nb'), 'a b');
  });
}
