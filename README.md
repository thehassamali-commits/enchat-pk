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

## Progress (schedule shortened by the instructor on Dec 1)

| Day | Work | Status |
| --- | --- | --- |
| Setup and chunks 1-3 | Plan, Figma, shared widgets, sign-in, chats, QR connect codes, saved settings | Done (v0.3.0) |
| Wed Dec 2 | Chunk 4 and 5: end-to-end encryption, server-enforced message rules, real safety code, app lock, panic PIN, screenshot block, guess limit | In progress |
| Thu Dec 3 | Chunk 6: two-phone test, security tests, bug fixing | Planned |
| Fri Dec 4 | Final: signed APK, v1.0.0, final docs, viva practice | Planned |
| Sat Dec 5 | Deadline (Sunday Dec 6 = buffer) | |

Per-person reports and viva questions: [docs/reports](docs/reports).
Evidence (screenshots of tests): [docs/evidence](docs/evidence).
Builds: see the **Releases** section of this repository.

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
