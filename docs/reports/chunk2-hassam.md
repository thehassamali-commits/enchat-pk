# Hassam: Chunk 2 (Nov 25-26): chat models, repository, database

**What I did**
- Models: `MessageRules`, `Conversation`, `ChatMessage`, and `ChatRepository`
  with a demo version that has sample chats (one sealed message).
- Database migration `002`: `connections` and `messages` tables with row level
  security, least-privilege grants, `is_member()` helper, `my_connections()`.
- Test **TST-04** (`supabase/tests/tst04_isolation.sql`): three fake people try
  to break the rules; everything is rolled back.
- Fixed CI after the merge: a coloured box between a `ListTile` and its Material
  hid the tap effect and failed 3 tests; `SettingGroup` now uses `Material`.
- Moved to `publishableKey` in `Supabase.initialize` (the old name was deprecated).

**Why**
- The "sealed until" rule is enforced by the database policy, so a modified app
  cannot read a sealed message early.
- Messages cannot be edited or deleted from the app (no grant, no policy).

**Security link:** SEC-07, TST-04 (user B cannot read user A's data).

**Likely viva questions**
1. *What does TST-04 prove?* An outsider cannot read or write a chat, nobody can
   send as someone else, sealed messages stay hidden from the receiver, and
   visitors who are not signed in get nothing.
2. *Why `security definer` and `set search_path = public`?* The function runs with
   the owner's rights, so it must not be tricked into using another schema.
3. *Why is TST-04 rolled back?* So no fake users stay in the project.

**Evidence:** `docs/evidence/chunk2/`.
