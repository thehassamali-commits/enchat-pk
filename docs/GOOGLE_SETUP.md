# Google sign in: setup (v1.5.0)

"Continue with Google" shows the list of Google accounts on the phone. The
person taps one and is signed in (no browser). The app gets a Google token
and gives it to Supabase.

You need TWO OAuth clients in Google Cloud:
- a **Web** client (its Client ID goes in env.json and in Supabase),
- an **Android** client (package name + SHA-1; Google uses it to trust the app).

## 1. App side
1. `flutter pub add google_sign_in`
2. Put the Web client ID in `env.json` as `GOOGLE_WEB_CLIENT_ID`.

## 2. Supabase: migration + test
1. SQL Editor > run `supabase/migrations/011_google_sign_in.sql`.
2. Run `supabase/tests/tst12_google_handle.sql` > "TST-12 PASSED". Screenshot
   it into `docs/evidence/chunk6/`.

## 3. Google Cloud Console (free)
1. Create project `Enchat`. OAuth consent screen: External, app name Enchat,
   your emails, then **Publish app**.
2. Create OAuth client ID > **Web application** > name `Enchat Web`.
   No redirect URI is needed for the phone list, but add
   `https://vtohqycrjrzzmqhdjeix.supabase.co/auth/v1/callback` anyway.
   Copy the Client ID and Client secret.
3. Get the SHA-1 of the key that signs your APK:
   - debug (what `flutter run` uses; also the release APK if you have no
     `android/key.properties`):
     `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`
   - release (if `android/key.properties` exists): same command with your
     keystore file, alias and password from that file.
4. Create OAuth client ID > **Android** > name `Enchat Android`, package name
   `pk.enchat.enchat_pk`, SHA-1 = the line "SHA1:" from step 3. Make one
   Android client per different SHA-1 you use.

## 4. Supabase: turn Google on
Authentication > Sign In / Providers > Google > Enable > paste the **Web**
Client ID and Client secret > Save. (If a "nonce" error shows up later, turn
on "Skip nonce checks" there.)

## 5. Test
`flutter run --dart-define-from-file=env.json` > Continue with Google > pick an
account in the list > "Choose your handle" (first time only) > chats.

## If it fails
- Message "failed (clientConfigurationError)" or a red error from Google:
  the Android client has the wrong SHA-1 or package name, or the Web client ID
  in env.json is wrong. Wait a few minutes after creating clients.
- "Google sign in is not set up in this build": `GOOGLE_WEB_CLIENT_ID` is
  missing from env.json (or you ran without `--dart-define-from-file`).
- "Google sign in failed. Try again.": the Web client ID/secret in Supabase
  do not match the one in env.json.
