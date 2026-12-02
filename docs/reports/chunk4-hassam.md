# Hassam: Chunk 4 (Dec 2): end-to-end encryption and message rules

**What I did**
- Migration `004_encryption_and_rules.sql`: `public_keys` table; the `messages`
  table is now closed to the app completely. The app can only call
  `send_message`, `fetch_messages`, `open_message` and `my_conversations`.
- The server refuses any message text that is not in the encrypted format
  (`v1.` + scrambled text), so it cannot be tricked into storing readable text.
- "Disappear after reading" and "open limit" are now enforced by the server:
  the receiver gets no text until `open_message` is called. Each open is
  counted, and at the limit the server erases the text for everybody.
- Dart: `MessageCrypto` (X25519 key agreement, HKDF-SHA256, AES-256-GCM),
  `IdentityService` (my key pair, private part in secure storage),
  `E2eeService` (encrypt, decrypt, pin the friend's key, safety digest),
  `SupabaseChatRepository` rewritten to use all of it.
- Tests: **TST-04** (14 checks), **TST-05** (10), **TST-06** (12, encryption and
  rules) in SQL; known-answer crypto tests in Dart (the numbers were made with a
  different program, Python, and our Dart code must give the same numbers).
- Packages added: `cryptography`, `flutter_secure_storage`.

**Why**
- The phones lock and unlock messages, so the server (and anyone who breaks into
  it) only sees scrambled text.
- Each message has an "extra check" (AAD) made of the chat and the sender, so a
  message cannot be copied into another chat or made to look like it came from
  somebody else.
- The first public key we see for a friend is remembered (TOFU). If it later
  changes, the app refuses to send or read until the person compares the safety
  code. That is how a man-in-the-middle would be noticed.
- Rules in the database, not in the app, so a modified app cannot skip them.

**Security links:** SEC-14 (E2EE), SEC-15 (rules enforced by the server), SEC-07
(no direct table access).

**Honest limits**
- No forward secrecy: the key stays the same. If someone steals a phone's private
  key, they can read that chat's old and new messages. (Fixing this needs a
  ratchet like Signal's. Not in this project.)
- Reinstalling the app makes a new key, so old messages cannot be read again.
- The server still sees who talks to whom and when (metadata).
- A receiver can photograph the screen or copy text while a message is open.
  "Disappear" cannot stop that. Screenshot blocking is Chunk 5.
- Old messages from before Chunk 4 are plain text and show as "Old message".
- "Verified" is not cleared automatically when a friend's key changes. The
  warning banner on the chat is what protects the person.

**Likely viva questions**
1. *Can you (the server owner) read our chats?* No. The server stores
   `v1.` + scrambled text and has no private keys.
2. *How do both phones get the same key without sending it?* Each has a key pair.
   My private key + your public key gives the same shared secret as your private
   key + my public key (X25519). HKDF turns it into the AES key.
3. *Why AES-GCM?* It hides the text AND detects any change. Tampering fails.
4. *What if the server swaps your friend's public key?* The first key is
   remembered. A different one triggers "safety code changed" and nothing is sent.
5. *What is not protected?* Metadata, screens, stolen phones, and old messages
   if a private key leaks (no forward secrecy).
6. *Why is the messages table closed?* So the app (or a stolen token) cannot read
   or edit rows directly. Only the four functions can, and they check the rules.

**Evidence:** `docs/evidence/chunk4/`.
