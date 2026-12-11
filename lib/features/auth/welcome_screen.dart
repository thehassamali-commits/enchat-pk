import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/info_card.dart';
import '../../app/glass.dart';
import '../../app/motion.dart';

/// Screen 2: Welcome. Owner: Abdullah.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The logo floats gently.
                      Floating(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: brandGradient,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.35),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.chat_bubble,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Chat that follows your rules.',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Enchat PK is for private one-to-one chats. '
                        'You decide how long each message lives.',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: AppColors.muted,
                        ),
                      ),
                      SizedBox(height: 24),
                      FadeSlideIn(
                        index: 1,
                        child: InfoCard(
                        icon: Icons.shield_outlined,
                        title: 'Only you two can read it',
                        description:
                            'Messages are locked on your phone and opened on '
                            'theirs. Not even we can read them.',
                      ),
                      ),
                      SizedBox(height: 12),
                      FadeSlideIn(
                        index: 2,
                        child: InfoCard(
                        icon: Icons.hourglass_empty,
                        title: 'You set the rules',
                        description:
                            'Make a message vanish, limit how often it opens, '
                            'or seal it until a time you pick.',
                      ),
                      ),
                      SizedBox(height: 12),
                      FadeSlideIn(
                        index: 3,
                        child: InfoCard(
                        icon: Icons.groups_outlined,
                        title: 'You choose who reaches you',
                        description:
                            'Only people you meet in person and scan can start '
                            'a chat with you.',
                      ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Get started',
                onPressed: () => context.go('/auth'),
              ),
              const SizedBox(height: 4),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => context.go('/auth?mode=login'),
                child: const Text('I already have an account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
