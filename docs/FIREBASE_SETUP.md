# Notifications (version 1.4.0): setup, step by step

Free tools only: Firebase (Spark plan) and Supabase. Do this once.
The app works without it; it just has no notifications.

## A. Firebase project (5 minutes)
1. Open https://console.firebase.google.com (sign in with the project Google
   account) > **Create a project** > name `enchat` > turn Google Analytics OFF > Create.
2. On the project page click the **Android icon** (Add app).
   - Android package name: `pk.enchat.enchat_pk`  (exactly)
   - App nickname: Enchat > **Register app**.
3. Click **Download google-services.json**. Open it with Notepad. You need four
   values from it (do NOT commit this file, and do not put it in the project):
   - `project_info > project_id`            -> FIREBASE_PROJECT_ID
   - `project_info > project_number`        -> FIREBASE_SENDER_ID
   - `client[0] > client_info > mobilesdk_app_id` -> FIREBASE_APP_ID
   - `client[0] > api_key[0] > current_key` -> FIREBASE_API_KEY
   Then click Next, Next, Continue to console (skip the other Firebase steps).
4. Add the four values to `env.json` (same file as SUPABASE_URL; it is
   gitignored). See `env.example.json`.

## B. Service account (lets Supabase send notifications)
1. Firebase > the gear icon > **Project settings** > **Service accounts**
   tab > **Generate new private key** > Generate. A `.json` file downloads.
   Keep it secret. Never commit it.
2. Same page, **Cloud Messaging** tab: "Firebase Cloud Messaging API (V1)"
   must say Enabled. If not, click the three dots > Manage API in Google
   Cloud Console > Enable.

## C. Supabase
1. SQL Editor: run `supabase/migrations/010_push_tokens.sql`, then
   `supabase/tests/tst11_push_tokens.sql` (must show `TST-11 PASSED`).
2. **Edge Functions** > **Deploy a new function** > **Via Editor** > name it
   exactly `push` > delete the sample code > paste ALL of
   `supabase/functions/push/index.ts` > **Deploy**.
3. Open the `push` function > **Details/Settings** > turn **Verify JWT** OFF > Save.
4. **Edge Functions > Secrets** > add two secrets:
   - `FIREBASE_SERVICE_ACCOUNT` = open the downloaded service account .json,
     copy EVERYTHING (from `{` to `}`) and paste it.
   - `WEBHOOK_SECRET` = any long random text (30+ characters). Remember it.
5. **Database > Webhooks** > **Create a new hook**, three times:

   | Name | Table | Events |
   |---|---|---|
   | push_messages | messages | Insert |
   | push_requests_new | friend_requests | Insert |
   | push_requests_update | friend_requests | Update |

   For each: Type = **Supabase Edge Functions**, Edge Function = `push`,
   Method POST, add an **HTTP header** `x-webhook-secret` with the same value
   as WEBHOOK_SECRET. Create webhook.

## D. Project
```
flutter pub add firebase_core firebase_messaging
dart fix --apply
flutter analyze
flutter test
flutter run --dart-define-from-file=env.json
```
Commit `pubspec.yaml` and `pubspec.lock`.

## E. Try it (two phones, A and B)
1. Both log in. Android asks "Allow Enchat to send notifications?": Allow.
   (This is the phone's own question; apps cannot skip it.)
2. A sends B a message while B's app is CLOSED (swipe it away): B's phone shows
   "Enchat: New message". Tap it: the app opens.
3. A sends B a friend request: B gets "New friend request"; tap opens Requests.
4. B accepts: A gets "Your friend request was accepted".
5. Settings > Notifications Off: B gets nothing. On again: works again.
6. Log out: no more notifications for that account on that phone.

## If nothing arrives
- Supabase > Edge Functions > push > **Logs** shows what happened.
- Supabase > Database > Webhooks: check the header and the function name.
- Is `FIREBASE_*` in env.json, and did you run with `--dart-define-from-file`?
- The phone must be online, and battery saver must not block Enchat.
- `403 forbidden` in the logs: `x-webhook-secret` differs from `WEBHOOK_SECRET`.

## Honest limits (write them in the report)
- The notification never contains the message text (it is encrypted; the
  server cannot read it). It only says "New message".
- Google's Firebase servers deliver the notification, so Google can see that a
  notification was sent to a phone (not what the message says).
- With the app open, lists refresh by themselves and the bell shows requests;
  there is no extra banner.
