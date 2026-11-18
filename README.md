# enchat.pk

A private one-to-one chat app where the sender sets rules on each message
(disappear after reading, open limit, sealed until) and the server enforces them.
Built with Flutter for the Mobile App Development course.

## Team and ownership

| Member | Branch | Owns |
| --- | --- | --- |
| Hassam | `hassam` | `lib/app`, `lib/shared`, backend, security, encryption |
| Abdullah | `abdullah` | `lib/features/auth`, `conversations`, `connect`, `chat` |
| Fawad | `fawad` | `lib/features/rules`, `safety`, `protection`, `profile` |

Rule: nobody pushes to `main`. Work on your own branch and open a pull request.
Somebody else merges it.

## Screens

Designed in Figma ("Enchat PK - App Screens v2"). Ten screens:
Splash and lock, Welcome, Sign up and Log in, Conversations, Meet to connect,
Chat, Rules panel, Safety code, Protection Center, Profile and sessions.

## Daily progress

| Day | Date | What was done | Who |
| --- | --- | --- | --- |
| 1-3 | Nov 12-14 | Plan, threat model, ten screens designed | Hassam |
| 4-5 | Nov 17 | Git setup, Flutter project, routes, CI, screen stubs | Hassam |

Full details and viva questions: [docs/REPORT.md](docs/REPORT.md).

## Run it

```
flutter pub get
flutter run
```
