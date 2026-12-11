# Enchat 1.1.0: guide for the testing team

Enchat is a private one-to-one chat app. The person who sends a message sets rules
on it, and the server enforces them: it can disappear after reading, open only a
limited number of times, or stay sealed until a chosen time. Messages are
end-to-end encrypted.

## Install (Android only)
1. Download `Enchat-v1.1.0.apk` from the Releases page of
   https://github.com/thehassamali-commits/enchat-pk
2. Open the file on the phone. If asked, allow "Install unknown apps" for your
   browser or file manager.
3. Open **Enchat**. You need **two phones (or two people)**: one is A, one is B.

## What is in 1.1.0
Sign up with an emailed code, and login; a first-run guide to the protections (with Skip); light and dark theme; a WhatsApp-style Chats list with search; connecting with a one-time code or QR; encrypted chat; message
rules (disappear after reading, open limit, sealed until); safety code check;
app lock with a 4 digit PIN, wait time after wrong PINs and a panic PIN; block
screenshots; hide chats when idle; unlock attempt log; log out everywhere.

## Things to try
**First time you open the app**
- A short guide explains each protection. Try Skip, and try turning some on. Every protection starts Off.
- Settings > Theme: Phone, Light or Dark.

**Account and connect**
- Sign up on A and B with different **real emails you can open** and different handles. The app shows "Check your email": type the code from the email. Try a wrong code, and "Send a new code". Try a handle that is taken.
- Log out and in. Try a wrong password.
- A shows a connect code, B types it or scans the QR. Try the same code twice.
- Type 5 wrong codes: the next try should say "Too many wrong codes".

**Chat**
- Send messages both ways. The chat should say "End-to-end encrypted".
- Open Safety code on both phones: the digits must be the same. Tap "Codes match".

**Message rules (A sends, B receives)**
- Open limit 2: B opens twice, then it must say it disappeared.
- Disappear after reading: B opens once, it is gone.
- Sealed for 1 hour: B must not see it.

**Protection (Protection Center)**
- Turn on App lock, choose a PIN and a panic PIN. Close and reopen the app.
- Enter 3 wrong PINs: the keys must stop for 30 seconds.
- Try to take a screenshot with "Block screenshots" on: it should be refused or black.
- Leave the app on a chat for 10 seconds: it should blur. Touch and hold to show.
- Profile (Me tab): the unlock attempts list and your real handle and email.
- **Panic PIN last:** it erases the keys on that phone and signs out.

## Please try to break it
Ideas: kill the app mid-message, turn the internet off and on, rotate the phone,
type very long messages or emoji, tap buttons quickly many times, change the
phone clock, use two accounts on one phone.

## Known limits (not bugs)
- No forward secrecy: if the key is lost (reinstall, panic PIN), old messages
  cannot be read again.
- The server can see who talks to whom and when, but not the message text.
- Another camera can still photograph the screen.
- A 4 digit PIN has 10 000 combinations. The waiting time is what protects it.
- Android only.
- Sign in with Google is available (v1.5): test it from Welcome > Sign up > Continue with Google.

## How to report a problem
Send one message per problem to the group:
```
Phone model and Android version:
App version: 1.1.0
What I did (steps):
What I expected:
What happened:
Screenshot or video (note: with "Block screenshots" on, screenshots are black,
so use another phone's camera):
```

## New in 1.2.0 (please test)
- Reply to a message (swipe right, or press and hold > Reply).
- Emojis come from your phone keyboard.
- Press and hold a message to select; Delete for me / Delete for everyone; Select all.
- Three dots > Clear chat.
- If the app says "Could not reach the server", switch between Wi-Fi and mobile data.

## New in 1.3.0 (please test)
- New chat > search a friend by handle or full email > Add. They accept from the
  bell icon. You can chat only after that.
- Settings > Change profile picture; check your friend sees it.
- Settings > "Let people find me" Off: you cannot be found.
- Settings > Delete my account (use a spare account!).

## New in 1.4.0 (please test)
- Allow notifications when Android asks. Close the app; ask a friend to message
  you: you should see "Enchat: New message". Tap it to open the app.
- Settings > Notifications switch Off/On.

## New in 1.7.0 (please test)
- Tap the "+" next to the message box > Photo from gallery (or Take a photo).
  Add a caption if you like and tap Send. Your friend sees the picture; tap it
  to open it full screen and pinch to zoom.
- When the message box is empty there is a microphone. Tap it (allow the
  microphone the first time), speak, then tap the send arrow. Tap the bin to
  throw the recording away. Your friend taps play to listen.
- Try the message rules (the tune button) on a photo: for example "open limit 1".
- Select your photo > Delete > Delete for everyone: it disappears for both.
- If something fails, tell us the message the app shows.
