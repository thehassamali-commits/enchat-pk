# enchat.pk

**Enchat** (enchat.pk): a private one-to-one chat app where the sender sets rules on each message
(disappear after reading, open limit, sealed until) and the server enforces them.
Built with Flutter for the Mobile App Development course.

## Team and ownership

| Member | Branch | Owns |
| --- | --- | --- |
| Hassam | `hassam` | `lib/app`, `lib/core`, `lib/shared`, backend, security, encryption |
| Abdullah | `abdullah` | `lib/features/auth`, `conversations`, `connect`, `chat` |
| Fawad | `fawad` | `lib/features/rules`, `safety`, `protection`, `profile` |

Rule: nobody pushes to `main`. Work on your own branch and open a pull request.
Somebody else merges it, and only when the checks are green.

## Screens

Designed in Figma ("Enchat PK - App Screens v2"). Ten screens: Splash and lock,
Welcome, Sign up and Log in, Conversations, Meet to connect, Chat, Rules panel,
Safety code, Protection Center, Profile and sessions.

## Status: version 1.0.0 (final)

| Stage | Work | Status |
| --- | --- | --- |
| Chunks 1-3 | Plan, Figma, shared widgets, sign-in, chats, QR connect codes, saved settings | Done (v0.3.0) |
| Chunks 4-5 | End-to-end encryption, server-enforced message rules, real safety code, app lock, panic PIN, screenshot block, guess limit | Done (v0.5.0) |
| Chunk 6 | Security tests, signed release APK, app name and icon, tester guide, final docs | Done (v1.0.0) |
| After release | Testing by another student group; fixes and touch-ups as 1.0.x | Ongoing |

**Download:** the signed APK is on the **Releases** page of this repository.
**Testing team:** read [docs/TESTER_GUIDE.md](docs/TESTER_GUIDE.md).
Per-person reports and viva questions: [docs/reports](docs/reports).
Evidence (screenshots of tests): [docs/evidence](docs/evidence).
Security test list: [docs/SECURITY_TESTS.md](docs/SECURITY_TESTS.md).
Branding and icon: [docs/BRANDING.md](docs/BRANDING.md).

## What is real and what is not (honest status)

- Real: sign up and login, one-time connect codes (5 wrong guesses per 10 minutes
  per account), chats in Supabase, **end-to-end encryption** (X25519 + HKDF +
  AES-256-GCM, keys only on phones), **disappear after reading, open limit and
  sealed until enforced by the server**, key pinning with a "safety code changed"
  warning, real safety code, **app lock** (PIN stored only as a salted hash, wait
  time after wrong PINs), **panic PIN** (wipes keys on the phone), **screenshot
  block** (Android secure window), hide chats when idle, unlock attempt log,
  private keyboard setting.
- Known limits: no forward secrecy; reinstalling the app or using the panic PIN
  loses the key, so old messages cannot be read again; metadata (who talks to
  whom, when) is visible to the server; a receiver can photograph the screen with
  another camera; a 4 digit PIN has only 10 000 combinations (the waiting time is
  what protects it); the encrypted messages stay on the server after a wipe.

## Security notes

- Row level security is on for every table. The `messages` table is closed to
  the app; only four functions can use it. Tests: `supabase/tests/`
  (TST-04 isolation, TST-05 connect codes, TST-06 encryption and rules,
  TST-07 code guess limit).
- The Supabase publishable key is safe in the app. The secret key and the
  database password are never in Git. `env.json` is never committed.

## Run it

```
flutter pub get
flutter run
```

To use the real backend, copy `env.example.json` to `env.json`, fill in your
Supabase values, and run:

```
flutter run --dart-define-from-file=env.json
```

## Build the signed release

1. Create a key once (see `START_HERE.md` of the final package, or the Flutter
   guide on app signing) and put `android/key.properties` next to it. Both stay
   out of Git (`*.jks` and `key.properties` are ignored).
2. `flutter build apk --release --dart-define-from-file=env.json`
3. The file is `build/app/outputs/flutter-apk/app-release.apk`.

Without `key.properties` the build falls back to the debug key, so everyone in the
team can still build.
