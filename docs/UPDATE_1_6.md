# Update 1.6.0: glass look (light + dark) and smooth animations

UI only: no feature, database or security change.

1. Unzip over the project (replace files). Edit `pubspec.yaml`: `version: 1.6.0+7`.
2. Delete nothing. No new packages.
3. `dart fix --apply`, `flutter analyze`, `flutter test`.
4. Try it: `flutter run --profile --dart-define-from-file=env.json` (profile mode
   shows the real smoothness; debug mode is slower).
5. Check light AND dark (Settings > Dark theme).

## What changed
- `lib/app/glass.dart`: aurora background, glass scaffold, glass panel/card.
- `lib/app/motion.dart`: press scale, fade + slide, count up, floating, pulse,
  shake, soft page transition.
- `lib/shared/widgets/sign_in_overlay.dart`: the "Signing you in" overlay.
- Every screen now sits on the glass backdrop; buttons, fields, cards and
  settings groups are glass; the bottom bar and message bar are floating glass.
- Android asks for the highest refresh rate (`MainActivity.kt`).
