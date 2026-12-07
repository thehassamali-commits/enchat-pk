# Branding

- **Name:** Enchat (launcher label). Full name in the app and docs: enchat.pk.
- **Icon:** a white chat bubble with a keyhole on a blue gradient: a private chat.
  Drawn by us with code (`docs/branding/make_icon.py`, Python and Pillow). It uses
  no stock art, no logo font and no other app's artwork.
- **Size:** the bubble fills about three quarters of the icon so it sits calmly on the launcher.
- **Colours:** blue gradient `#3B82F6` to `#1E3AAE`, white bubble. The app's main
  blue is `#2563EB` (`lib/app/theme.dart`).
- **Files:** `docs/branding/enchat-icon-512.png` (store size), `enchat-icon-1024.png`.
  Android icons are in `android/app/src/main/res/` (legacy, round, adaptive with a
  separate foreground, and a single-colour version for Android 13 themed icons).
- **Package id:** `pk.enchat.enchat_pk` (unchanged, so existing data and the
  screenshot-block code keep working).
