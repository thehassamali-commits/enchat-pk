import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_screen.dart';

/// Chat. Owner: Abdullah.
/// Replace the body of build() with the real design from Figma.
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Chat',
      owner: 'Abdullah',
      links: [('Rules panel', '/rules'), ('Safety code', '/safety'), ('Back to Chats', '/chats')],
    );
  }
}
