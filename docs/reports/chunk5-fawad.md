# Fawad: Chunk 5 (Dec 2): the Protection Center and Profile become real

**What I did**
- **PIN setup screen** (`PinSetupScreen`): choose a 4 digit PIN twice, then
  optionally add a different secret **panic PIN**. It also has a *change* mode
  (asks the current PIN first) and a *verify* mode (only checks the PIN).
- **Protection Center:**
  - Turning "App lock with panic PIN" **On** without a PIN opens the setup. If the
    person leaves, the switch goes back to Off.
  - Choosing the **Maximum** preset does the same.
  - Turning the lock **Off** asks for the current PIN first, so a stranger holding
    an unlocked phone cannot just switch it off.
  - A "Change PIN or panic PIN" row appears once a PIN exists.
  - The switch texts now describe what really happens.
- **Profile:** shows the real handle and email, the real unlock attempt list (or
  "The log is off"), "Log out everywhere" (ends all sessions) and **"Erase all chats
  on this phone"**, which deletes the encryption key from this phone and signs out.
- Tests: PIN setup (create, different PINs, panic PIN rules, verify, change, no lock
  available), Protection Center lock behaviour, Profile (real data, log, erase).

**Why**
- A switch that is On but has no PIN would give a false feeling of safety, so the
  screen refuses to leave it On without a PIN.
- Asking the PIN before turning the lock Off closes an easy way around the lock.

**Security link:** SEC-13, SEC-14.

**Honest limits**
- "Erase all chats on this phone" removes the key here. The encrypted messages stay
  on the server, unreadable without the key.
- The PIN can be reset only by erasing the keys (we have no "forgot PIN" on
  purpose, because that would be a way around the lock).

**Likely viva questions**
1. *Why is the lock Off switch asking for the PIN?* So the lock cannot be removed by
   someone who just picked up the phone.
2. *What is the panic PIN for?* If someone forces you to open the app: it wipes the
   keys and looks like a normal unlock.
3. *What does "Erase all chats" really erase?* The private key and what depends on
   it (remembered keys, verified marks), then signs out.

**Evidence:** `docs/evidence/chunk5/`.
