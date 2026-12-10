# Update 1.5.0: sign in with Google
1. Unzip over the project (replace files). Edit `pubspec.yaml`: `version: 1.5.0+6`.
2. `flutter pub add google_sign_in`
3. Do `docs/GOOGLE_SETUP.md` (migration 011, test tst12, Google Cloud, Supabase,
   `GOOGLE_WEB_CLIENT_ID` in env.json).
4. `flutter analyze`, `flutter test`, then `flutter run --dart-define-from-file=env.json`.
