import 'config.dart';

/// The web address of a profile picture, from the path the database keeps.
/// Null when the person has no picture (or in demo mode).
String? avatarUrlFor(String? path) {
  if (path == null || path.isEmpty || !AppConfig.useSupabase) return null;
  return '${AppConfig.supabaseUrl}/storage/v1/object/public/avatars/$path';
}
