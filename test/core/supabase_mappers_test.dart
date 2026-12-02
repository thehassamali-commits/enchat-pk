import 'package:enchat_pk/core/chat/supabase_chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a conversation row becomes a Conversation', () {
    final chat = conversationFromRow({
      'id': 'c1',
      'other_handle': 'ayesha',
      'last_at': '2026-11-27T10:00:00+00:00',
      'has_messages': true,
      'created_at': '2026-11-20T10:00:00+00:00',
    }, verified: true);
    expect(chat.id, 'c1');
    expect(chat.handle, 'ayesha');
    expect(chat.lastMessage, 'Encrypted message');
    expect(chat.verified, isTrue);
    expect(chat.lastActivity.toUtc(), DateTime.utc(2026, 11, 27, 10));
  });

  test('a chat with no messages says so', () {
    final chat = conversationFromRow({
      'id': 'c2',
      'other_handle': 'bilal',
      'last_at': '2026-11-20T10:00:00+00:00',
      'has_messages': false,
      'created_at': '2026-11-20T10:00:00+00:00',
    });
    expect(chat.lastMessage, 'No messages yet');
    expect(chat.verified, isFalse);
  });

  Map<String, dynamic> row({
    bool fromMe = true,
    bool needsOpen = false,
    String? goneAt,
    String? sealed,
    int openCount = 0,
  }) =>
      {
        'message_id': 'm1',
        'sender_id': 'user-1',
        'body': 'v1.x',
        'disappear_after_reading': true,
        'open_limit': 3,
        'sealed_until': sealed,
        'open_count': openCount,
        'gone_at': goneAt,
        'created_at': '2026-11-27T10:00:00+00:00',
        'from_me': fromMe,
        'needs_open': needsOpen,
      };

  test('a message row keeps its rules, owner and open count', () {
    final message = messageFromFetchRow(
      row(sealed: '2026-11-28T09:00:00+00:00', openCount: 1),
      'c1',
      'hello',
    );
    expect(message.id, 'm1');
    expect(message.conversationId, 'c1');
    expect(message.text, 'hello');
    expect(message.fromMe, isTrue);
    expect(message.senderId, 'user-1');
    expect(message.rules.disappearAfterReading, isTrue);
    expect(message.rules.openLimit, 3);
    expect(message.rules.sealedUntil!.toUtc(), DateTime.utc(2026, 11, 28, 9));
    expect(message.openCount, 1);
    expect(message.opensLeft, 2);
    expect(message.gone, isFalse);
  });

  test('a message that must be opened, and a gone message', () {
    final waiting =
        messageFromFetchRow(row(fromMe: false, needsOpen: true), 'c1', '');
    expect(waiting.needsOpen, isTrue);
    expect(waiting.text, '');

    final gone = messageFromFetchRow(
      row(fromMe: false, goneAt: '2026-11-27T11:00:00+00:00'),
      'c1',
      '',
    );
    expect(gone.gone, isTrue);
  });
}
