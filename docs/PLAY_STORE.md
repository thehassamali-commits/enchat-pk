# Publishing Enchat on Google Play, step by step

Facts checked on 16 December 2026 against Google's own help pages:
- A personal developer account costs a one-time 25 USD. Pakistan is a supported country.
- New personal accounts must run a **closed test with at least 12 testers for 14 days in a row** before Production is unlocked.
- New apps must **target Android 16 (API 36)**.
- Review of the production application usually takes up to 7 days.

Realistic timeline: account approval 1 to 5 days, closed test 14 days, production review about 7 days. Start today and expect to be live around the middle of January.

---

## Phase A. Fix the duplicate email bug (version 1.7.1)

What was wrong: when an email already had an account, Supabase hides that fact
(for privacy) and answers as if sign up worked, so the app opened the code screen and
no code ever came. The app now checks the answer and shows
"This email already has an account. Log in instead."

1. `git checkout main`, `git pull`, `git checkout hassam`, `git merge main`.
2. Unzip `hassam_v1.7.1.zip` over the project folder (say yes to replace).
3. Open `pubspec.yaml` and change the version line to `version: 1.7.1+10`.
4. Run `dart fix --apply`, `flutter analyze`, `flutter test` (all must be green).
5. Test on a phone: sign up again with an email that already has an account. You must see the new message.
6. `git status` (no env.json, key.properties, *.jks, google-services.json, *.apk), then `git add .`, `git commit -m "v1.7.1: stop sign up with an email that already has an account; Play Store files"`, `git push origin hassam`.
7. Open the pull request. Abdullah or Fawad merges it after CI is green. Then tag `v1.7.1` and publish a GitHub release (like before).

## Phase B. Prepare the things Google asks for

1. **Your support email.** Open these three files in Notepad, press Ctrl+H, replace `YOUR_EMAIL_HERE` with the email you want the public to see, and save:
   `docs/privacy-policy.html`, `docs/delete-account.html`, `docs/play/STORE_LISTING.md`.
   Use an email you are happy to show publicly.
2. **Put the privacy policy online (free).** After the files are merged to `main`: GitHub repository, Settings, Pages, Source "Deploy from a branch", Branch `main`, folder `/docs`, Save. After a minute these open:
   - https://thehassamali-commits.github.io/enchat-pk/privacy-policy.html
   - https://thehassamali-commits.github.io/enchat-pk/delete-account.html
3. **Publish the Google sign-in screen.** Google Cloud Console, your Enchat project, Google Auth Platform, Audience. If it says "Testing", press **Publish app**. If you skip this, only the test users you added can use Continue with Google. Enchat asks only for name and email, so no Google review is needed.
4. **Demo account for the Play reviewers.** Reviewers cannot read your email, so make one account in the app yourself (sign up with a spare Gmail, enter the code). Keep its email and password for Phase D, step 8.
5. **Screenshots.** Take 4 to 8 on your phone: Welcome, Chats list, a chat with a photo, a voice note, Protection Center, Profile. Phone screenshots must be PNG or JPEG, 16:9 or 9:16, each side between 320 and 3840 px. If Android refuses (a chat rule blocks screenshots), use a chat without that rule or another screen.

## Phase C. Build the release file (.aab)

Google Play wants an **app bundle (.aab)**, not an APK.

1. Open `android/app/build.gradle.kts` (or `build.gradle`). Check that `targetSdk` is `flutter.targetSdkVersion` (Flutter 3.50 uses 36) or 36. If it is a smaller number, change it to 36.
2. Check `key.properties` and your `.jks` keystore are on your PC (the same ones used for the GitHub APK). Make a second backup copy of both on a USB drive or private cloud. If you ever lose this key you cannot update the app by the normal way.
3. Run:
   `flutter build appbundle --release --dart-define-from-file=env.json`
4. The file is `build\app\outputs\bundle\release\app-release.aab`. Rename a copy to `Enchat-v1.7.1.aab`. Do not commit it to GitHub.

## Phase D. Play Console

1. **Create the account.** https://play.google.com/console/signup, choose **Personal**, pay 25 USD (card), fill your real legal name and address, and verify your identity (ID card or passport) and your phone. Google may ask you to confirm with an Android phone and the Play Console app. Wait for the "approved" email.
2. **Create the app.** All apps, Create app. Name: `Enchat - Private Chat`. Default language: English. Type: **App**. **Free**. Tick the two declarations.
3. **Dashboard, "Set up your app".** Fill every task using `docs/play/STORE_LISTING.md`:
   - Privacy policy: the GitHub Pages link.
   - App access: "All or some functionality is restricted", add the demo account and the reviewer note from the file.
   - Ads: No.
   - Content rating: run the questionnaire (answers are in the file).
   - Target audience: 18 and over.
   - Data safety: copy the table in the file. Account deletion URL: the delete-account page.
   - Government app: No. Financial features: None. Health: None.
4. **Main store listing.** Name, short description, full description (copy from the file), app icon `docs/play/app-icon-512.png`, feature graphic `docs/play/feature-graphic-1024x500.png`, your phone screenshots. Category Communication, contact email, website.
5. **Create the closed test.** Testing, Closed testing, Create track (name it "friends"). Create release, accept **Play App Signing** when asked (recommended: Google keeps the final signing key, your keystore becomes the upload key), upload `Enchat-v1.7.1.aab`, release name `1.7.1`, release notes "First test release", save, then Send for review.
6. **Make Google sign in work in the Play version (important).** Play re-signs your app with its own key, so the SHA-1 changes. Play Console, your app, Test and release, **App integrity**, App signing, copy the **SHA-1 certificate fingerprint** of the app signing key. Add it in two places:
   - Firebase Console, Project settings, your Android app, Add fingerprint.
   - Google Cloud Console, Credentials, the Android OAuth client of `pk.enchat.enchat_pk`: if it allows one SHA-1 only, create a second Android client with the Play SHA-1.
   Keep your own upload SHA-1 too, so GitHub APKs keep working. Wait about 10 minutes. Do not download a new `google-services.json` unless Firebase says so; if you do, never commit it.
7. **Get 12 or more testers (use 15 to be safe).** Ask classmates, the testing team and friends who have an Android phone and a Gmail address. Create a Google Group (groups.google.com) and add everyone, or paste their emails into the track's Testers tab. Copy the **opt-in link**, send it, and ask each person to open it, tap "Become a tester", and install Enchat from the Play Store. They must **stay opted in for 14 days in a row** and open the app now and then. Tell them not to leave the test early.
8. **Reviewer demo account.** Already in step 3 (App access). Make sure the account still works.
9. **Day 14 or later: apply for production.** Dashboard, "Apply for production". Answer the three parts honestly: how you found testers, what they used and the feedback you fixed, who the app is for. Submit. Google answers in about 7 days.
10. **Production release.** Production, Create release, choose the same tested build (or a newer one), pick countries (start with Pakistan or all), Send for review. After approval the app is live on the Play Store.

## Phase E. After going live

- **Every update** needs a higher build number: change `1.7.1+10` to `1.7.2+11`, build a new .aab, upload it to Production.
- **Supabase free plan pauses a project after about a week with no use.** If the app shows "Could not reach the server", open the Supabase dashboard and press Restore. Keep the app in use, or open the dashboard once a week.
- **Email codes** still go through your Gmail sender, which has a daily sending limit and may land in Spam. An own domain is the only full fix.
- **Policy note.** Google expects chat apps to let people block or report abusers. Enchat is invite-only (connect code or friend request) and a user can delete a connection, which is the answer to give if the reviewer asks. If a reviewer asks for more, tell me and I will add a Block and Report button.
- Do not share the keystore, `key.properties`, `env.json` or any password in chat or on GitHub.
