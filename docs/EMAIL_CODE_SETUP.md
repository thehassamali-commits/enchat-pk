# Email code (OTP) setup: Supabase settings

New people now type a code that is emailed to them before their account is created.
The app works in BOTH cases, so it is safe to copy the app files first:
- Supabase "Confirm email" OFF  : sign up works as before (no code).
- Supabase "Confirm email" ON   : the new "Check your email" screen appears.
Do the Supabase settings first, then test with a real email.

## Supabase settings (about 15 minutes)
Menu names may be slightly different on your screen; look for the same words.

**A. Email sending (needed, or nobody gets a code).** Supabase's built-in email only
sends to your own team members and a few per hour. For the testing group you need
your own mail account:
1. Use a Gmail account (a new one for the project is best). Google account >
   Security > turn on 2-Step Verification, then search "App passwords" and create
   one named "Enchat". Copy the 16-letter password.
2. Supabase > Project Settings > Authentication > **SMTP Settings** (or
   Authentication > Emails > SMTP): switch on "Enable custom SMTP".
   - Sender email: the Gmail address
   - Sender name: Enchat
   - Host: `smtp.gmail.com`   Port: `465`
   - Username: the Gmail address   Password: the 16-letter app password
3. Save. Never put this password in the app or in Git.

**B. Make the email carry a code.** Authentication > Emails (Templates) >
**Confirm signup**:
- Subject: `Your Enchat code`
- Body: 
```
<h2>Welcome to Enchat</h2>
<p>Your code is:</p>
<h1>{{ .Token }}</h1>
<p>Type it in the app to finish creating your account. If you did not sign up, ignore this email.</p>
```
(`{{ .Token }}` is what makes it a code, not a link.)

**C. Turn it on.** Authentication > Sign In / Providers > **Email**:
- "Confirm email": ON
- (If you see "Email OTP length", leave 6.)  Save.

## Test it
1. Build and install: `flutter run --release --dart-define-from-file=env.json`
2. Sign up with a REAL email you can open. The app shows "Check your email".
3. Open the email, type the code. You land in Chats.
4. Wrong code: "That code is wrong or expired. Try again."
5. "Send a new code": a new email arrives (wait about a minute between sends).
6. Log in with a never-confirmed account: it also goes to the code screen.
Screenshot step 2 and the email into `docs/evidence/chunk6/`.

## If the email never arrives
- Check spam. Check Supabase > Logs > Auth for "smtp" errors.
- Gmail error "Username and Password not accepted": the app password was copied
  wrong, or 2-Step Verification is off.
- Quick way out: set "Confirm email" back to OFF. The app keeps working.

## Not included: Google sign-in
It needs a change to the database (profiles need a handle, Google users have none),
a "choose your handle" screen, a Google Cloud project and the SHA-1 fingerprint of
your release key. That is a separate task for tomorrow (version 1.2.0).
