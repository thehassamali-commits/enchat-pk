import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_screen.dart';

/// Rules panel. Owner: Fawad.
/// Replace the body of build() with the real design from Figma.
class RulesPanelScreen extends StatelessWidget {
  const RulesPanelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Rules panel',
      owner: 'Fawad',
      links: [('Back to Chats', '/chats')],
    );
  }
}
