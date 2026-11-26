import 'package:enchat_pk/core/chat/chat_repository.dart';
import 'package:enchat_pk/core/chat/mock_chat_repository.dart';
import 'package:enchat_pk/features/conversations/conversations_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _app(ChatRepository repo) {
  return Provider<ChatRepository>.value(
    value: repo,
    child: const MaterialApp(home: ConversationsScreen()),
  );
}

void main() {
  testWidgets('shows a spinner first, then the chats', (tester) async {
    await tester.pumpWidget(
      _app(MockChatRepository(delay: const Duration(milliseconds: 50))),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('@ayesha'), findsOneWidget);
    expect(find.text('@bilal'), findsOneWidget);
    expect(find.text('@sara.k'), findsOneWidget);
  });

  testWidgets('a verified chat shows the shield and unread count', (tester) async {
    await tester.pumpWidget(_app(MockChatRepository(delay: Duration.zero)));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.verified_user), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('with no chats it explains how to start', (tester) async {
    await tester.pumpWidget(
      _app(MockChatRepository(delay: Duration.zero, empty: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('No chats yet'), findsOneWidget);
  });
}
