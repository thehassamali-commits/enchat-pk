# Test checklist (Thursday). Two phones, release build

Fawad runs this on two phones (A = Hassam's, B = brother's). Mark each line.
For any problem: a screenshot, what you tapped, what you expected, what happened.
Send the list to the group. Do NOT fix by guessing.

## 1. Account and connect
- [ ] A: Sign up with a new email and handle. Handle already taken shows an error.
- [ ] A: Log out, log in again. Wrong password shows "Wrong email or password".
- [ ] B: Sign up. A shows a connect code, B types it. Both see the chat in Chats.
- [ ] B types the same code again: "wrong, already used or expired".
- [ ] B types 5 wrong codes: the next try (even a right code) says "Too many wrong codes".
- [ ] A shows a code and waits 6 minutes: B's try says expired.

## 2. Chat and encryption
- [ ] A sends "Salam": B sees it within 10 s. Subtitle says "End-to-end encrypted".
- [ ] Supabase Table Editor > messages: `body` starts with `v1.` and is unreadable.
- [ ] Both: Chat > Safety code: the 60 digits are the SAME. Tap "Codes match" on both.
- [ ] Chats list shows "Encrypted message", never the text.

## 3. Message rules
- [ ] Open limit 2: B sees "Tap to open", opens (1 open left), opens again, it disappears.
- [ ] Disappear after reading: B opens once, it is gone.
- [ ] Sealed for 1 hour: B does not see it. A sees "Sealed until ...".
- [ ] A sees "opened N times" under its own message.

## 4. App lock
- [ ] Protection > turn "App lock" On: PIN setup opens. Leave it: the switch is Off again.
- [ ] Set PIN 2580 and panic PIN 9753. Close the app, open it: the PIN screen appears.
- [ ] Wrong PIN: "2 tries left". Third wrong PIN: "Wait 30 s". The keys do nothing during the wait.
- [ ] Close the app during the wait and open it again: still waiting.
- [ ] Right PIN: the app opens (signed in: Chats).
- [ ] Leave the app 30 s (home button), come back: the PIN screen appears.
- [ ] Leave the app 3 s, come back: no PIN asked.
- [ ] Turn the lock Off: the PIN is asked first.

## 5. Other protections
- [ ] "Block screenshots" On: a screenshot says "Can't take screenshot" (or is black).
- [ ] Recent-apps view: the app preview is hidden.
- [ ] "Hide chats when idle": after 10 s without touching the app is blurred; touch and hold shows it.
- [ ] "Private keyboard" On: the keyboard shows no suggestions in the chat box.
- [ ] Profile: the unlock attempts list shows the tries above (Correct PIN / Wrong PIN).
- [ ] Profile shows the right handle and email.

## 6. Panic PIN (do this LAST, it erases keys on that phone)
- [ ] Enter the panic PIN 9753 at the PIN screen: the app opens at Welcome (signed out).
- [ ] Profile (after logging in again): the unlock log shows a normal success, nothing that gives the panic away.
- [ ] Old messages from before now show as unreadable (new key). Say so in the report; this is expected.

## 7. Release build
- [ ] The app works from the release APK (not only flutter run): sign in, send a message.
