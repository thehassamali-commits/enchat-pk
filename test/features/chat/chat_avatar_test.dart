import 'package:enchat_pk/core/models/conversation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a copy of a chat keeps the friend\'s picture', () {
    final chat = Conversation(
      id: 'c1',
      handle: 'ayesha',
      lastMessage: 'x',
      lastActivity: DateTime(2026, 12, 1),
      avatarUrl: 'https://example.com/a.jpg',
    );
    expect(chat.copyWith(unread: 2).avatarUrl, 'https://example.com/a.jpg');
  });
}
