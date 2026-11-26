# Hassam: daily log

## Days 4-5 (Nov 17): Git setup and Flutter skeleton

**What we did**
- Created the private GitHub repository and one branch per member.
- Created the Flutter project (Android only) and added `go_router`.
- Built the shared skeleton: theme colours from Figma, routes for all ten
  screens, a bottom tab bar, and stub screens with owners named.
- Added CI (`flutter analyze` and `flutter test` on every push) and Dependabot.

**Why**
- One folder per feature means the team rarely edits the same file.
- CI catches a broken push straight away.

**Security link:** SEC-19 (dependency updates) started with Dependabot.

**Likely viva questions**
1. *Why does each member have a branch?* So unfinished work never breaks `main`,
   and a pull request lets a teammate check it first.
2. *What does CI do?* It runs the analyzer and the tests on GitHub on every push.
3. *Why go_router?* All routes live in one file and the bottom tabs keep their state.

## Chunk 1 (Nov 21-23): foundation, validation, backend start

_(Hassam writes this entry when the chunk is done. See HASSAM_chunk1.md.)_


## Chunk 2 (Nov 25-26): chat data model and isolation

**What I built**
- Models (MessageRules, Conversation, ChatMessage) and a ChatRepository with a mock
- Tables: connections and messages, with row level security
- Functions: connect_with_handle, my_connections, is_member
- TST-04 isolation test (13 checks)

**Security link**
- SEC-07 row level security on both tables
- TST-04 user B cannot read or write user A's chat
- "Sealed until" is enforced in the database policy, not in the app
- No update or delete policy: messages cannot be edited from the app
- Least privilege: the anon role has no access; clients cannot set open_count

**Viva questions**
1. Why is `sealed_until` checked in the database and not in the app?
   A modified app could skip an app check. The database policy cannot be skipped.
2. Why is there no insert policy on `connections`?
   People connect only through `connect_with_handle`, which checks the rules.
3. What is `security definer` and why use it for `is_member`?
   The function runs with its owner's rights, so the policy can look at
   `connections` without being blocked by that table's own rules.
4. What is still missing?
   Real encryption (the server can read `body` today). Chunk 4 encrypts it.
5. What can `connect_with_handle` leak?
   It tells a signed-in person whether a handle exists. Chunk 3 connects through
   a scanned code instead, which avoids guessing handles.