# Hassam: Chunk 6 (final): security tests, signed release, branding

**What I did**
- **Wired Chunks 4 and 5 together** (PR #23): `main.dart` now starts the app lock,
  the screenshot block and the unlock log; `MainActivity.kt` has the `FLAG_SECURE`
  method channel. Tested on two phones with the full checklist
  (`docs/TEST_CHECKLIST.md`); screenshots are in `docs/evidence/chunk4` and `chunk5`.
- **Fixed Fawad's red pull request** (#22): three `unnecessary_underscores` lint
  infos in tests, found from the CI log, and the profile test timeout (a mock with a
  delay hangs under Flutter's fake clock, so the setup runs in `tester.runAsync`).
- **Ran the database tests** on the real Supabase project: migrations 004 and 005
  and TST-04 to TST-07 all passed.
- **Security tests** (`docs/SECURITY_TESTS.md`): RLS on every table, no secret key in
  Git or in the APK, packages checked, and attack tries from outside the app.
- **Release:** v0.5.0 pre-release, then v1.0.0 signed with our own key
  (`android/key.properties` and the `.jks` file are never committed).
- **Branding:** app name **Enchat**, and an original icon (chat bubble with a
  keyhole) drawn with code, in all Android sizes including the adaptive and
  themed versions. See `docs/BRANDING.md`.
- **For the testing group:** `docs/TESTER_GUIDE.md` (install, what to try, known
  limits, how to report a bug).

**Why**
- A debug-signed APK is not something to hand to other people. A release key means
  the APK is ours and later versions can update it without uninstalling.
- Keeping the key and passwords out of Git means a stranger who reads our public
  repository cannot publish a fake "update" to our app.

**Honest limits**
- The icon and name are not registered trademarks. The name may exist elsewhere.
- If the signing key file is lost, we cannot publish an update that installs over
  the old app; people would have to uninstall first.
- Tested on Android phones only (two real phones). No iPhone build.
- Security tests are our own checks. A real penetration test or code audit by an
  expert has not been done.

**Likely viva questions**
1. *Why sign the APK with your own key?* It proves later versions come from us and
   lets Android install updates over the old app.
2. *Where is the key and what if it leaks?* Only on my computer and one backup,
   never in Git. If it leaks, we make a new key and ask testers to reinstall.
3. *What is in the APK that is secret?* Nothing. Only the Supabase publishable key,
   which is meant to be public; the database is protected by row level security.
4. *How did you prove the rules cannot be bypassed from the app?* The `messages`
   table is closed to the app. Only four functions can use it, and SQL tests
   TST-04 to TST-07 try to break them.
5. *What would you do next?* Forward secrecy (a ratchet), more tests on more
   phones, and an outside review.

**Evidence:** `docs/evidence/chunk6/` and the earlier chunk folders.
