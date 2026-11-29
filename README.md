# enchat.pk

A private one-to-one chat app where the sender sets rules on each message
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

## Progress

| Chunk | Dates | Goal | Status |
| --- | --- | --- | --- |
| Setup | Nov 12-18 | Plan, Figma, Git, Flutter skeleton, CI | Done |
| 1 | Nov 21-23 | Shared widgets, sign-in UI, Protection Center and Profile UI, Supabase start | Done |
| 2 | Nov 24-26 | Chats, Connect, Chat UI; Rules panel and Safety code; database for connections and messages | Done (release v0.2.1) |
| 3 | Nov 27-Dec 1 | Real messaging, QR connect codes, saved settings | Done |
| 4 | Dec 2-6 | End-to-end encryption and message rules | Planned |
| 5 | Dec 7-11 | Real protections: screenshot block, app lock, panic PIN | Planned |
| 6 | Dec 12-15 | Attack and hardening, then signed APK and deployment | Planned |

Per-person reports and viva questions: [docs/reports](docs/reports).
Evidence (screenshots of tests): [docs/evidence](docs/evidence).
Builds: see the **Releases** section of this repository.

## What is real and what is not (honest status after Chunk 3)

- Real: sign up and login, one-time connect codes (QR or typed), chats stored in
  Supabase, "sealed until" enforced by the server, settings saved on the phone.
- Not yet: encryption (messages are readable on the server until Chunk 4),
  "disappear after reading" and open limit enforcement (Chunk 4), screenshot
  block, app lock and panic PIN (Chunk 5), limits on wrong code guesses (Chunk 6).

## Security notes

- Row level security is on for every table. Tests: `supabase/tests/`
  (TST-04 isolation, TST-05 connect codes).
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
