import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_screen.dart';

/// Sign up / Log in. Owner: Abdullah.
/// Replace the body of build() with the real design from Figma.
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Sign up / Log in',
      owner: 'Abdullah',
      links: [('Go to Chats', '/chats')],
    );
  }
}
