import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_screen.dart';

/// Splash & lock. Owner: Abdullah.
/// Replace the body of build() with the real design from Figma.
class SplashLockScreen extends StatelessWidget {
  const SplashLockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Splash & lock',
      owner: 'Abdullah',
      links: [('Go to Welcome', '/welcome')],
    );
  }
}
