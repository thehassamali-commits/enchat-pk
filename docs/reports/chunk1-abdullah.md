# Abdullah: Chunk 1 (Nov 21-23): sign-in screens

**What I did**
- PIN pad widget, Splash/lock screen, Welcome screen, Sign up and Log in screen,
  each with widget tests.

**Why**
- The PIN pad is one reusable widget, so the lock screen and later screens share it.
- Forms check input before anything is sent (using Hassam's validators).

**Security link:** SEC-03 (input validation), password field hides text.

**Likely viva questions**
1. *Why a separate PIN pad widget?* Reuse and one place to test.
2. *Where is the validation?* In shared validators, so every form checks the same way.
3. *What does a widget test do?* It builds the screen without a phone and taps it.
