# Changelog

## 1.2.0
- New chat screen: friendly header with avatar, day labels (Today, Yesterday),
  rounded bubbles, dark-theme colours.
- Reply to a message: swipe it to the right, or press and hold, then Reply.
  The quote travels inside the encrypted text, so the server cannot see it.
- Emoji panel (smiley button next to the box).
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
