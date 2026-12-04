# Abdullah: Chunk 4 (Dec 2): opening messages and showing the rules

**What I did**
- The Chat screen now handles the new message states:
  - **Tap to open** for messages with an open limit or "disappear after reading".
    A confirm box says what will happen ("Not now" / "Open").
  - **N opens left** under the message.
  - **This message disappeared** after the limit.
  - The sealed lock for a message not yet released.
- The opened text is kept in memory only (never saved on the phone).
- If a friend's key changed, the chat shows a clear warning with a button to
  "Compare safety code". Nothing is sent until the person compares it.
- The chat subtitle says "End-to-end encrypted" with the server, and
  "Demo chat. Not encrypted." in demo mode.
- Tests: tap to open, "Not now", the erased note, key-changed view, open counts.

**Why**
- Opening is an action the person chooses, because it uses up an open (or erases
  the message). The confirm box stops accidents.
- Keeping opened text only in memory means closing the app really forgets it.

**Security link:** SEC-15 (rules visible and enforced), SEC-14.

**Honest limits**
- The receiver can still screenshot or photograph an open message until Chunk 5
  adds the screenshot block (and even then, a second camera works).
- An opened text disappears from the screen when the chat is closed, even if the
  message still has opens left. That is on purpose.

**Likely viva questions**
1. *Where does the opened text live?* In memory of the chat screen. Not on disk.
2. *Who counts the opens?* The server (`open_message`). The app only shows it.
3. *What if I change the app to skip the confirm box?* The server still counts
   the open when the app asks for it, and the server decides when to erase.

**Evidence:** `docs/evidence/chunk4/`.
