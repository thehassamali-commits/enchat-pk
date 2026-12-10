import '../../core/auth/auth_repository.dart';

/// Where to go once somebody is signed in: a Google account that has not
/// chosen a handle yet goes to "Choose your handle", everybody else to the
/// chats.
Future<String> routeAfterSignIn(AuthRepository repo) async {
  if (!repo.isSignedIn) return '/welcome';
  return await repo.needsHandle() ? '/choose-handle' : '/chats';
}
