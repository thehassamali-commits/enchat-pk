import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_screen.dart';

/// Welcome. Owner: Abdullah.
/// Replace the body of build() with the real design from Figma.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Welcome',
      owner: 'Abdullah',
      links: [('Go to Sign up', '/auth')],
    );
  }
}
