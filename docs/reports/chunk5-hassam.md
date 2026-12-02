# Hassam: Chunk 5 (Dec 2): real protections, and the limit on code guessing

**What I did**
- **App lock service** (`AppLockService`): a 4 digit PIN, stored only as a salted
  hash (PBKDF2-HMAC-SHA256) in the phone's secure storage. The PIN is never stored.
- **Wrong guesses:** after 3 wrong PINs the app makes you wait 30 s, then 60 s,
  120 s ... up to 15 minutes. The wait is stored too, so closing the app does not
  reset it.
- **Panic PIN:** a second secret PIN. Entering it wipes the encryption keys on this
  phone, forgets the verified friends and signs out. From outside it looks like a
  normal unlock, and the unlock log records it as a normal success.
- **Screenshot block:** a small Android channel (`MainActivity.kt`) turns on
  `FLAG_SECURE` when "Block screenshots" is On. Screenshots, screen recording and
  the recent-apps preview then show black.
- **Unlock attempt log:** `UnlockLog` keeps the last 20 tries (time and yes/no only,
  never the PIN).
- **Real Profile data:** the Profile now shows the real handle and email, and
  "Log out everywhere" ends all sessions of the account (global sign out).
- **Migration 005 (SEC-12):** one account may make only 5 wrong connect-code
  guesses in 10 minutes. The 6th try is refused even with a right code.
- Tests: Dart unit tests for the lock, log, screen guard and wipe; SQL test
  **TST-07** (7 checks). TST-04, TST-05 and TST-06 still pass after 005.

**Why**
- A 4 digit PIN has only 10 000 possibilities, so a strong hash alone would not
  help. The waiting time is what makes guessing impractical, and the hash plus
  secure storage make sure the PIN cannot be read from the phone.
- The panic PIN protects a person who is forced to open the app: the keys are gone,
  so even the server's copies of the messages can no longer be read on this phone.
- Connect codes are 10 characters (about 10^12 options) and live 5 minutes. The
  guess limit makes brute force on the server impossible in that time.

**Security links:** SEC-12 (code guessing), SEC-13 (device protections), SEC-14.

**Honest limits**
- The screenshot block cannot stop another camera pointing at the screen.
- 4 digit PIN: someone who can read the phone's secure storage with special tools
  (rooted phone) could still try all 10 000 PINs offline. The Android Keystore
  makes that hard but it is not impossible.
- The panic wipe removes keys on THIS phone. The encrypted messages stay on the
  server (nobody can read them without the key), and the person can sign in again
  with a new key.
- The code-guess limit is per account. Someone could make many accounts. Supabase
  limits sign-ups, but we do not add our own limit on that.
- The idle blur and privacy cover are a Flutter screen, not the system. On some
  phones the recent-apps preview is taken before the cover appears; the screenshot
  block (FLAG_SECURE) is what really protects it.

**Likely viva questions**
1. *Is the PIN stored?* No. Only a salted PBKDF2 hash, in secure storage.
2. *Why wait times instead of just "3 tries"?* A person can try again later, but the
   waiting makes 10 000 guesses take far too long.
3. *What does the panic PIN do and why does it look normal?* It deletes the keys,
   signs out and shows an empty app; it is logged like a normal unlock so an
   attacker watching cannot tell.
4. *How is the screenshot block done?* Android's `FLAG_SECURE` window flag, set from
   Flutter through a method channel.
5. *How do you stop someone guessing connect codes?* 40-bit codes, 5 minute life,
   single use, and 5 wrong guesses per 10 minutes per account (migration 005).
6. *Why does a wrong code return null and not an error?* An error cancels the
   whole database step, including the record of the failed try.

**Evidence:** `docs/evidence/chunk5/`.
