# Abdullah: Chunk 5 (Dec 2): lock screen, lock on return, hide when idle

**What I did**
- **Splash and lock screen** now uses the real PIN check. If the app lock is On and a
  PIN exists, the PIN pad appears; if not, the splash goes straight on (to Chats if
  signed in, otherwise Welcome). The old demo PIN `1234` is removed from the code.
- **PinLockPanel**: one PIN panel used by the Splash and by the lock that appears
  when you come back. It shows tries left ("2 tries left before a wait"), and a
  countdown during a wait. While waiting the keys do nothing.
- **LockGate**: wraps the whole app and adds three protections:
  1. If the app was away for more than 15 seconds, the PIN screen covers it again.
  2. While the app is in the background it is covered (recent-apps view).
  3. "Hide chats when idle": after 10 seconds without a touch the app is blurred;
     touch and hold to show it.
- Tests: PIN panel (right PIN, wrong PIN, wait, panic PIN, backspace) and the gate
  (locks after a long time, not after a short one, not when the switch is Off,
  covers in the background, idle blur and long press, touch restarts the timer).

**Why**
- The lock screen only shows things. The decision (right PIN, tries, waiting time)
  is made by `AppLockService`, so a modified screen cannot skip the waiting time.
- The panic PIN calls the same "unlocked" path as the real PIN, so nothing on the
  screen gives it away.

**Security link:** SEC-13.

**Honest limits**
- The cover and blur are drawn by the app. If the phone is taken apart (or the
  app is killed) nothing is shown anyway. The real screenshot block is Android's
  secure window (Hassam's part).
- The 15 second grace period is a convenience choice: a very quick return does not
  ask for the PIN again.

**Likely viva questions**
1. *Where is the PIN checked?* In `AppLockService`, not in the screen.
2. *What happens after 3 wrong PINs?* The service answers "wait N seconds" and the
   screen blocks input and counts down.
3. *Why does the lock appear when I come back to the app?* `LockGate` listens to
   the app lifecycle: it notes when the app left and checks the time on return.

**Evidence:** `docs/evidence/chunk5/`.
