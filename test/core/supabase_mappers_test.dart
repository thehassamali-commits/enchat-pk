import 'package:enchat_pk/core/chat/supabase_chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a conversation row becomes a Conversation', () {
    final chat = conversationFromRow({
      'id': 'c1',
      'other_handle': 'ayesha',
      'last_body': 'see you',
      'last_at': '2026-11-27T10:00:00+00:00',
      'created_at': '2026-11-20T10:00:00+00:00',
    }, verified: true);
    expect(chat.id, 'c1');
    expect(chat.handle, 'ayesha');
    expect(chat.lastMessage, 'see you');
    expect(chat.verified, isTrue);
    expect(chat.lastActivity.toUtc(), DateTime.utc(2026, 11, 27, 10));
  });

  test('a chat with no messages says so and uses the connect time', () {
    final chat = conversationFromRow({
      'id': 'c2',
      'other_handle': 'bilal',
      'last_body': null,
      'last_at': null,
      'created_at': '2026-11-20T10:00:00+00:00',
    });
    expect(chat.lastMessage, 'No messages yet');
    expect(chat.lastActivity.toUtc(), DateTime.utc(2026, 11, 20, 10));
    expect(chat.verified, isFalse);
  });

  Map<String, dynamic> row({String sender = 'me', String? sealed}) => {
        'id': 'm1',
        'connection_id': 'c1',
        'sender_id': sender,
        'body': 'hello',
        'disappear_after_reading': true,
        'open_limit': 3,
        'sealed_until': sealed,
        'created_at': '2026-11-27T10:00:00+00:00',
      };

  test('a message row keeps its rules and knows who sent it', () {
    final mine = messageFromRow(row(sealed: '2026-11-28T09:00:00+00:00'), 'me');
    expect(mine.fromMe, isTrue);
    expect(mine.text, 'hello');
    expect(mine.rules.disappearAfterReading, isTrue);
    expect(mine.rules.openLimit, 3);
    expect(mine.rules.sealedUntil!.toUtc(), DateTime.utc(2026, 11, 28, 9));

    final theirs = messageFromRow(row(sender: 'other'), 'me');
    expect(theirs.fromMe, isFalse);
    expect(theirs.rules.sealedUntil, isNull);
  });
}
