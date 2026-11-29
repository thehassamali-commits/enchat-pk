# Hassam: Chunk 1 (Nov 21-23): foundation, validation, backend start

**What I did**
- Shared code everybody uses: input checks (`validators.dart`), the four screen
  states Loading / Empty / Content / Error (`ui_state.dart`, `state_views.dart`),
  shared buttons, text field, info banners and setting rows.
- Sign-in logic behind an interface: `AuthRepository` with a demo version
  (`MockAuthRepository`) and a real one (`SupabaseAuthRepository`).
- Supabase started: migration `001_profiles.sql` (profiles table, row level
  security, a trigger that creates the profile, `handle_available()`).
- Keys stay out of Git: `env.json` is ignored and passed with
  `--dart-define-from-file`.

**Why**
- Screens only know the interface, so the team can build screens with demo data
  and switch to the real backend without changing any screen.
- A user can read and change only their own profile row (SEC-07).

**Security link:** SEC-07 (row level security), SEC-02 (no secrets in Git),
SEC-03 (input validation).

**Likely viva questions**
1. *Why a repository interface?* Screens do not care where data comes from; tests
   use the demo version and run without internet.
2. *Is the Supabase publishable key a secret?* No, it is meant to be in the app.
   The secret/service_role key must never be in the app or in Git.
3. *Why is there no insert policy on profiles?* A trigger creates the row, so a
   user cannot invent profiles for other people.
