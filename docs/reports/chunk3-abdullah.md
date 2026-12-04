# Abdullah: Chunk 3 (Nov 27-Dec 1): real QR connect and live chats

**What I did**
- Meet to connect: a real QR picture (`qr_flutter`), the code in words, "Works once,
  until HH:MM", Make a new code, a camera scanner (`mobile_scanner`) in its own
  file `qr_scanner_view.dart`, and typing a code by hand.
- Chat and Chats list refresh by themselves (5 s and 8 s). The chat says
  "Not encrypted yet".
- Tests with a fake camera and a fake repository.

**Why**
- Only `qr_scanner_view.dart` knows the camera package. A package change breaks
  one file, and tests can replace it.
- The camera sees one QR many times a second, so `_busy` and a 5-second memory of
  the last code stop us hammering the server.
- `ConnectPayload.parse` rejects anything that is not a 10-character hex code
  before it reaches the server.
- Polling, not Realtime, so the server's "sealed until" rule always applies.

**Security link:** SEC-08 (meet to connect), SEC-13.

**Honest limits:** with "Meet to connect only" On, this phone only scans; the
server always needs a code whatever the switch says. Wrong guesses are not
limited yet (Chunk 6).

**Likely viva questions**
1. *What is inside the QR?* `enchat:connect:` plus a one-time code, nothing secret
   about you.
2. *What if someone photographs my QR?* It works once and for 5 minutes only, and
   a new code cancels the old one.
3. *Why cancel the timer in `dispose()`?* Otherwise it keeps running after the
   screen is gone.
4. *What does `_version` do?* A slow background fetch cannot overwrite a message
   we just sent.

**Evidence:** screenshots in `docs/evidence/chunk3/`.
