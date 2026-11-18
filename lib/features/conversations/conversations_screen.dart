import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_screen.dart';

/// Conversations. Owner: Abdullah.
/// Replace the body of build() with the real design from Figma.
class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Conversations',
      owner: 'Abdullah',
      links: [('Open a chat', '/chat')],
    );
  }
}
