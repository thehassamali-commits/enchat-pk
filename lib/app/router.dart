import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/auth_screen.dart';
import '../features/auth/choose_handle_screen.dart';
import '../features/auth/splash_lock_screen.dart';
import '../features/auth/verify_email_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/onboarding/protection_tour_screen.dart';
import '../features/people/find_people_screen.dart';
import '../features/people/requests_screen.dart';
import '../features/connect/connect_screen.dart';
import '../features/conversations/conversations_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/protection/protection_center_screen.dart';
import '../features/rules/rules_panel_screen.dart';
import '../features/safety/safety_code_screen.dart';
import 'main_shell.dart';

/// A page that fades in (splash to the next screen, login to home).
CustomTransitionPage<void> _fade(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 380),
    transitionsBuilder: (context, animation, secondary, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

/// All routes of the app. Owner: Hassam.
/// Each screen file belongs to Abdullah or Fawad (see README).
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => _fade(state, const SplashLockScreen()),
    ),
    GoRoute(
      path: '/welcome',
      pageBuilder: (context, state) => _fade(state, const WelcomeScreen()),
    ),
    GoRoute(
      path: '/auth',
      pageBuilder: (context, state) => _fade(state, const AuthScreen()),
    ),
    GoRoute(
      path: '/choose-handle',
      builder: (context, state) => const ChooseHandleScreen(),
    ),
    GoRoute(
      path: '/tour',
      builder: (context, state) => const ProtectionTourScreen(),
    ),
    GoRoute(
      path: '/verify',
      builder: (context, state) => VerifyEmailScreen(
        email: state.uri.queryParameters['email'] ?? '',
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/chats',
            builder: (context, state) => const ConversationsScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/connect',
            builder: (context, state) => const ConnectScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/protection',
            builder: (context, state) => const ProtectionCenterScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ]),
      ],
    ),
    GoRoute(path: '/find', builder: (context, state) => const FindPeopleScreen()),
    GoRoute(
      path: '/requests',
      builder: (context, state) => const RequestsScreen(),
    ),
    GoRoute(path: '/chat', builder: (context, state) => const ChatScreen()),
    GoRoute(path: '/rules', builder: (context, state) => const RulesPanelScreen()),
    GoRoute(path: '/safety', builder: (context, state) => const SafetyCodeScreen()),
  ],
);
