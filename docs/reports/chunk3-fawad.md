# Fawad: Chunk 3 (Nov 27-Dec 1): settings and verified friends are remembered

**What I did**
- `ProtectionSettings` saves the switches that are On as JSON through a
  `KeyValueStore` and loads them at start.
- The Safety code screen saves "verified" per friend and shows Verified straight
  away next time. The Chats list shows the verified mark.
- Tests: saved and restored, presets saved, everything Off remembered, broken data ignored.

**Why**
- "Nothing saved" (first run, keep the Private preset) is different from "saved as
  an empty list" (everything Off). A test proves we do not confuse them.
- Reading broken data must never crash the app, so load and save use `try/catch`.
- `unawaited(_save())` keeps the switch feeling instant.

**Security link:** SEC-13 and Chunk 5 (these are the switches that later do the work).

**Honest limits:** storage is not secret (only switch positions and handles; never
keys). "Verified" means the demo code was compared, until real key fingerprints in Chunk 4.

**Likely viva questions**
1. *Where are the switches stored?* On the phone, through `KeyValueStore`.
2. *What if the saved data is damaged?* It is ignored and the defaults are used.
3. *Why is the store passed in?* Tests use a memory store, the app uses the
   phone's storage.

**Evidence:** screenshots in `docs/evidence/chunk3/`.
