# Fawad: Chunk 6 (final): protection, profile and test fixes

**What I did**
- Finished my Chunk 5 work (real safety code, PIN setup and change, real
  Protection Center, real Profile) and it was merged as PR #22.
- The first CI run of PR #22 was red because of lint infos in the tests
  (`unnecessary_underscores`) and a profile test that timed out. Both were fixed
  (`(_, _)` for unused builder arguments, and `tester.runAsync` for the sign-up
  setup) and the checks turned green before the merge.
- Final check: `flutter analyze` shows no issues and `flutter test` passes
  (the full suite ran with all three branches merged).

**Why**
- CI runs `flutter analyze` and `flutter test` on every pull request, so small
  problems are caught on the pull request and not by the testers.

**Honest limits**
- The safety code proves both phones hold the same keys only if the two people
  really compare it (in person or on a call). If they do not compare, a
  man-in-the-middle on first contact could go unnoticed.
- The profile's unlock list is stored on the phone and is erased with the data.

**Likely viva questions**
1. *What is the safety code and what does it prove?* A number made from both
   public keys; if both phones show the same digits, no one swapped the keys.
2. *What happens if a friend's key changes?* The app warns that the safety code
   changed and asks you to check it again (key pinning, TOFU).
3. *Why does turning the lock Off ask for the PIN?* So a stranger holding an
   unlocked phone cannot switch the protection off.

**Evidence:** `docs/evidence/chunk4/` (safety code) and `docs/evidence/chunk5/`.
