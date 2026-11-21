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
Somebody else merges it.

## Screens

Designed in Figma ("Enchat PK - App Screens v2"). Ten screens: Splash and lock,
Welcome, Sign up and Log in, Conversations, Meet to connect, Chat, Rules panel,
Safety code, Protection Center, Profile and sessions.

## Progress

| Chunk | Dates | Goal | Status |
| --- | --- | --- | --- |
| Setup | Nov 12-18 | Plan, Figma, Git, Flutter skeleton, CI | Done |
| 1 | Nov 21-23 | Shared widgets, sign-in UI, Protection Center and Profile UI, Supabase start | In progress |
| 2 | Nov 24-26 | Conversations, Connect, Chat UI; Rules panel and Safety code UI; database for connections and messages | Planned |
| 3 | Nov 27-Dec 1 | Real messaging, QR connect, saved settings | Planned |
| 4 | Dec 2-6 | End-to-end encryption and message rules | Planned |
| 5 | Dec 7-11 | Real protections: screenshot block, app lock, panic PIN | Planned |
| 6 | Dec 12-15 | Attack and hardening, then signed APK and deployment | Planned |

Daily logs and viva questions are in [docs/REPORT.md](docs/REPORT.md).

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

`env.json` is never committed.
