import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_screen.dart';

/// Safety code. Owner: Fawad.
/// Replace the body of build() with the real design from Figma.
class SafetyCodeScreen extends StatelessWidget {
  const SafetyCodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Safety code',
      owner: 'Fawad',
      links: [('Back to Chats', '/chats')],
    );
  }
}
