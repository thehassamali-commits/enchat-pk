# Version 1.3.0: what to do

## 1. Supabase (once)
SQL Editor > New query > paste ALL of the file > Run, in this order:
1. `supabase/migrations/007_friend_requests.sql`
2. `supabase/migrations/008_profile_pictures.sql`
3. `supabase/migrations/009_delete_account.sql`
(Each says "Success. No rows returned". Run 006 first if you have not.)

Then the tests (each must show PASSED; screenshot them into `docs/evidence/chunk6/`):
- `supabase/tests/tst09_friend_requests.sql` -> `TST-09 PASSED: all 10 checks ok`
- `supabase/tests/tst10_delete_account.sql` -> `TST-10 PASSED: all 5 checks ok`

Check the picture storage: Supabase > Storage should show a bucket `avatars`
(public). If migration 008 fails on the bucket line, create it by hand:
Storage > New bucket > name `avatars` > Public bucket ON > Save, then run the
four `create policy` blocks of the file again.

## 2. Project
```
flutter pub add image_picker
dart fix --apply
flutter analyze
flutter test
```
`flutter pub add` changes `pubspec.yaml` and `pubspec.lock`: commit both.

## 3. Try it (two phones or two accounts, A and B)
- A: Chats > "New chat" > type B's handle (3 letters+) or B's full email > Add.
- B: bell icon on Chats (red number) > Accept. Both now see the chat.
- A: Settings > Change profile picture. B sees it in the Chats list.
- Turn "Let people find me" Off in B: A can no longer find B.
- Protection > "Meet to connect only" On: the search closes ("Meet in person").
- Settings > Delete my account (type DELETE): the account and chats are gone;
  the friend's chat list no longer shows it.
- Use a spare test account for the delete test.

## Honest limits (write them in the report)
- Profile pictures are stored in a public bucket: anyone with the exact link
  can see the picture. The link contains a long random id.
- Anyone can try emails one by one, but only 30 searches per 10 minutes, only
  exact emails match, and "Let people find me" can be switched off.
