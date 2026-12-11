# Update 1.7.0: photos and voice notes (encrypted)

## What you get
- "+" next to the message box: photo from the gallery or the camera, with an
  optional caption. Tap a picture to open it full screen (zoom with two fingers).
- Microphone (shown when the box is empty): tap to record up to 2 minutes, then
  send, or tap the bin to throw it away. A voice note has play / pause and a
  progress bar.
- Replies, selecting, copy and the message rules (sealed until, open limit,
  disappear after reading) work with photos and voice notes too.
- "Delete for everyone" removes the stored file as well.

## How it is protected (for the viva)
1. The phone makes the picture smaller (1600 px, JPEG 80), or records AAC audio.
2. It creates a NEW random 256-bit key for that one file and scrambles the file
   with AES-256-GCM. The storage path is part of the integrity check, so the
   server cannot swap one file for another.
3. Only the scrambled bytes go to a PRIVATE Supabase Storage bucket
   (`chat-media`). Storage rules: only the two people of the chat can read a
   file; only the sender can upload or remove in their own folder; a file is at
   most 5 MB.
4. The key, the path, the size, the picture size and the voice length are put
   INSIDE the normal end-to-end encrypted message. So the server learns only
   that "a message and a file of some size exist".
5. Because the key lives in the message, the message rules protect the file:
   when the server erases a message (read once, open limit, delete for
   everyone) the key is erased with it. The leftover file can never be opened.

Honest limits (say them in the viva): the server can see the file size and
when it was uploaded; there is no forward secrecy (same as text); a friend can
save a picture with a screenshot or keep a copy of a voice note by recording
the speaker. Files of a deleted account stay in the bucket as unreadable bytes.
Free Supabase storage is 1 GB in total: a photo is about 0.2 to 0.6 MB and a
minute of voice about 0.5 MB.

## Steps
1. Unzip over the project (replace files). Edit `pubspec.yaml`:
   `version: 1.7.0+9`.
2. Add the packages:
   ```
   flutter pub add image_picker record audioplayers path_provider
   ```
   (`image_picker` may already be there from the profile picture; that is fine.)
3. Supabase > SQL Editor: run `supabase/migrations/012_chat_media.sql`, then
   `supabase/tests/tst13_chat_media.sql` > "TST-13 PASSED". Screenshot it into
   `docs/evidence/chunk6/`.
   Check: Storage shows a bucket `chat-media` and it says Private.
4. `dart fix --apply`, `flutter analyze`, `flutter test`.
5. Run on two phones:
   `flutter run --dart-define-from-file=env.json`
   Allow the microphone the first time. Send a photo and a voice note both ways.
6. Branch `hassam`, commit, push, PR, a teammate merges after green CI.

## Files
- `lib/core/media/`: `media_ref.dart`, `media_crypto.dart`, `media_store.dart`,
  `supabase_media_store.dart`, `mock_media_store.dart`, `device_media.dart`
  (small interfaces), `device_media_impl.dart` (the only file that uses
  image_picker, record and audioplayers).
- `lib/features/chat/media_widgets.dart`: picture, voice player, recording bar,
  attach sheet, caption dialog.
- `lib/core/models/message_payload.dart`, `chat_message.dart`,
  `lib/features/chat/chat_screen.dart`, `message_bubble.dart`, `lib/main.dart`.
- `android/app/src/main/AndroidManifest.xml`: microphone permission.
- Tests: `test/core/media_crypto_test.dart`, `test/features/chat/chat_media_test.dart`.
