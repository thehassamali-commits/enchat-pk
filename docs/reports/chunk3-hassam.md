# Hassam: Chunk 3 (Nov 27-Dec 1): real chats, connect codes, saved settings

**What I did**
- Migration `003_connect_codes.sql`: `connect_codes` table (closed to the app),
  `create_connect_code()`, `redeem_connect_code()`, `my_conversations()`.
  The old `connect_with_handle()` is switched off, so the only way to connect is
  an in-person code.
- Tests **TST-04** (updated) and **TST-05** (10 checks on codes and the chat list).
- Dart: `KeyValueStore` (memory + shared preferences), `VerifiedContacts`,
  `ConnectRepository` (demo + Supabase), `ConnectPayload`, and
  `SupabaseChatRepository`. `main.dart` picks Supabase or demo parts.
- Packages added: `qr_flutter 4.1.0`, `mobile_scanner 7.5.0`, `shared_preferences 2.5.6`.
- Release build fix: added the `INTERNET` permission (Flutter has it only in debug
  builds); published `v0.2.1`.

**Why**
- A code works once, for 5 minutes, never for its owner. Every failure gives the
  same message, so nobody can learn which codes exist.
- The database decides what a person may see, not the app.

**Security finding:** Supabase gives every new function to the `anon` role
automatically, and `revoke ... from public` does not remove it. TST-05 caught it
and migration 003 revokes `anon` by name.

**Honest limits**
- Messages are stored readable until Chunk 4 (encryption).
- "Disappear after reading" and the open limit are saved but not enforced yet.
- No limit on wrong code guesses yet (Chunk 6, SEC-12).
- The safety code is made from handles, not keys (Chunk 4).
- Chats update by polling every 5 s, not instantly.

**Likely viva questions**
1. *Why can't I connect by typing a handle any more?* It would let anybody
   connect with anybody. A one-time code proves we met.
2. *Why polling and not Realtime?* Realtime delivers at insert time, which would
   ignore the "sealed until" rule.
3. *What stops someone reading the connect_codes table?* Row level security with
   no policy, and no grant to the app roles. Only the two functions can use it.
4. *Is `shared_preferences` safe for keys?* No. It holds only non-secret settings.
   Keys go to secure storage in Chunk 4.

**Evidence:** `docs/evidence/chunk3/` (003 success, TST-04 and TST-05 passed,
two-phone test).
