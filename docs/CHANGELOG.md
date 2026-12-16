# Changelog

## 1.7.1
- Fix: signing up with an email that already has an account is now refused with
  "This email already has an account. Log in instead." (before, the app went to
  the code screen and no code came).
- Play Store files: `docs/PLAY_STORE.md` (step-by-step guide),
  `docs/play/` (listing text, icon 512, feature graphic), privacy policy and
  account deletion web pages (`docs/privacy-policy.html`, `docs/delete-account.html`).

## 1.7.0
- Send photos (gallery or camera, with an optional caption) and voice notes
  (up to 2 minutes). Tap "+" for a photo; tap the microphone (when the box is
  empty) to record, then send or throw it away.
- Pictures and voice notes are scrambled on the phone (AES-256-GCM, a new key
  for every file) before they are uploaded. The key travels inside the
  encrypted message, so Supabase cannot open a file. Message rules (sealed,
  open limit, disappear after reading) work for them too.
- "Delete for everyone" also removes the stored file.
- New: migration `012_chat_media.sql` (private storage bucket + rules), test
  `tst13_chat_media.sql`, packages `image_picker`, `record`, `audioplayers`,
  `path_provider`, microphone permission.

## 1.6.1
- Added a hint on the verify screen to check the Spam folder for the code.
- Clearer verification email text.

## 1.6.0
- New glass look in light and dark mode: coloured backdrop, see-through cards,
  buttons and fields, floating bottom bar and message bar.
- Smooth animations: press scale, fade-in lists, new-message entry, pop-in unread
  badge, soft page changes, "Signing you in" overlay with a check mark, shake on
  a failed log in.
- Log out shows a spinner. Android uses the highest refresh rate.
- No change to features, database or security.

## 1.5.0
- "Continue with Google" on the sign up / log in screen.
- A Google account first gets a temporary handle, then a "Choose your handle"
  screen (once per account). Normal accounts are not changed.
- Needs migration 011 and the setup in `docs/GOOGLE_SETUP.md`.

## 1.4.0
- Phone notifications (Firebase): new message, new friend request, request
  accepted. They never show the message text.
- Settings > Notifications switch. Logging out, "Erase all chats" and the panic
  PIN also stop notifications for that account on that phone.
- Needs Firebase + Supabase setup: `docs/FIREBASE_SETUP.md`.

## 1.3.0
- Find people by handle (first 3 letters or more) or by exact email.
- Friend requests: finding someone does not start a chat. Send a request; the
  chat starts only after they accept. Bell icon on the Chats screen shows
  waiting requests (Accept, Decline, Cancel).
- Settings > "Let people find me" switch. "Meet to connect only" (Protection)
  switches it off and hides the search.
- Search is limited to 30 per 10 minutes.
- Profile picture (Settings > Change profile picture). Friends see it in the
  Chats list and in the chat.
- Delete my account (Settings): erases the account, the chats and all messages
  for both people. Needs typing DELETE.
- Needs migrations 007, 008, 009 and the new package `image_picker`
  (`docs/UPDATE_1_3.md`).

## 1.2.0
- New chat screen: friendly header with avatar, day labels (Today, Yesterday),
  rounded bubbles, dark-theme colours.
- Reply to a message: swipe it to the right, or press and hold, then Reply.
  The quote travels inside the encrypted text, so the server cannot see it.
- Emojis: use your phone keyboard (Gboard etc.); the app has no emoji panel of its own.
- Buttons explain themselves: tooltips on every button, and an empty chat shows
  a short guide (no popups).
- Delete messages: press and hold to select (one, several, or Select all),
  then Delete for me, or Delete for everyone (your own messages only).
  Menu > Clear chat hides the whole chat on this phone.
- Needs migration 006 in Supabase (`docs/UPDATE_1_2.md`).

## 1.1.0
- Smaller, calmer app icon.
- Dark theme (Settings > Theme: Phone, Light, Dark).
- Every protection now starts Off. A first-run guide (with Skip) explains each one.
- Other info popups and notices removed; only errors and confirmations remain.
- New WhatsApp-style Chats list: avatars, unread badges, All/Unread filter, search,
  "New chat" button.
- New Settings screen (was "Me").
- Sign up verifies the email with a code (needs the Supabase settings in
  `docs/EMAIL_CODE_SETUP.md`).

## 1.0.0
- First signed release: encrypted chat, message rules, safety code, app lock,
  panic PIN, screenshot block, unlock log.
