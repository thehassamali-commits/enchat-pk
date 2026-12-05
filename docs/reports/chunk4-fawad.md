# Fawad: Chunk 4 (Dec 2): the real safety code

**What I did**
- `SafetyCode.fromDigest`: turns the 64-byte fingerprint of both phones' public
  keys into 12 groups of 5 digits. Each 4 bytes become one number, and we keep
  the last 5 digits (`% 100000`).
- The Safety code screen now asks the encryption service for the real digest.
  Both phones must show the same 60 digits.
- If the friend's key changed, the screen shows a red "This code is NEW" banner.
- "Codes match" saves Verified and **trusts the new key**. "Codes do not match"
  removes Verified.
- Demo mode keeps the old demo code with a yellow "Demo code" banner.
- Tests: the digits match the Python answer, short digest refused, leading zeros
  kept, screen shows the real code, key-changed banner, "Codes match" trusts the key.

**Why**
- The comparison only means something if it is made from the real keys. If a
  stranger sat between us, the keys (and so the digits) would be different.
- Using the CURRENT key (not the remembered one) lets the person see the NEW code
  before deciding to trust it.

**Security link:** SEC-14, protection against man-in-the-middle.

**Honest limits**
- It only works if the two friends really compare the digits in person (or by a
  voice call they can trust).
- "Verified" stays on after a key change; the red banner is what warns the person.

**Likely viva questions**
1. *Why 60 digits?* About 200 bits of the fingerprint, easy to read aloud and hard
   to fake by chance.
2. *Why is the code the same on both phones?* The two public keys are sorted
   before they are hashed, so the order does not matter.
3. *What does "Codes match" do besides showing Verified?* It tells the encryption
   service to trust the friend's current key.

**Evidence:** `docs/evidence/chunk4/`.
