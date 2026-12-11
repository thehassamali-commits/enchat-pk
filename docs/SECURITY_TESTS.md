# Security tests (Hassam, Thursday)

Run each, tick it, screenshot the result into `docs/evidence/chunk6/`.

## Database (Supabase SQL Editor)
- [ ] TST-04 isolation passes (14 checks)
- [ ] TST-05 connect codes passes (10 checks)
- [ ] TST-06 encryption and rules passes (12 checks)
- [ ] TST-07 guess limit passes (7 checks)
- [ ] TST-13 chat media storage passes (7 checks)
- [ ] Supabase > Authentication > Policies: every table shows RLS enabled
      (`profiles`, `connections`, `messages`, `connect_codes`, `public_keys`, `code_failures`).

## Secrets
- [ ] In the project folder run:
      `git log --all -p -S "service_role"` and `git log --all -p -S "sb_secret"`
      Expected: nothing found.
- [ ] `git ls-files | grep env.json` shows nothing (env.json is not in Git).
- [ ] Open the release APK as a zip (rename .apk to .zip). Search `env` and `secret`: the only key inside is the
      publishable key. (The secret key is NOT in the app.)

## Packages
- [ ] `flutter pub outdated` : write down anything major that is behind.
- [ ] `flutter analyze` : No issues found.
- [ ] `flutter test` : All tests passed.

## Attack tries (on the real server, with two accounts)
- [ ] Account B cannot read account A's chat (it is not B's): the app shows nothing.
- [ ] With the app signed out, open the Supabase REST URL for `messages` in a browser:
      `https://<project>.supabase.co/rest/v1/messages?select=*` with only the publishable key
      (header `apikey`). Expected: permission denied / empty.
- [ ] Same for `public_keys` and `connect_codes`: denied.

## Pictures and voice notes (v1.7)
- [ ] Supabase > Storage > `chat-media` is marked PRIVATE (not public).
- [ ] Open the Storage bucket and download one uploaded file: it is unreadable
      bytes (not a picture, not audio). The key is not on the server.
- [ ] Account C (not in the chat) opens
      `https://<project>.supabase.co/storage/v1/object/chat-media/<path>` with
      its own login token: denied.
- [ ] Send a photo with "open limit 1" or "disappear after reading": after it
      is opened the message shows "disappeared" and the picture cannot be seen
      again.
