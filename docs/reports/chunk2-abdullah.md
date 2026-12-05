# Abdullah: Chunk 2 (Nov 25-26): Chats, Meet to connect, Chat

**What I did**
- Chats list (loading / empty / content / error with Retry, pull to refresh),
  Meet to connect screen (demo picture), Chat screen with message bubbles, a
  rules strip and a composer.
- The composer follows the **Private keyboard** switch (no autocorrect,
  suggestions or personalised learning).

**Why**
- Screens read data only through `ChatRepository`, so Chunk 3 swaps in Supabase
  without touching them.
- A sealed message from the other person shows a lock instead of its text.

**Security link:** SEC-13 (private keyboard).

**Honest limit:** the chat was demo data and labelled so.

**Likely viva questions**
1. *How does the chat get its messages?* `context.read<ChatRepository>()`; the
   screen does not know if it is demo or real.
2. *What is `UiState`?* One value that is Loading, Empty, Content or Error, so the
   screen always handles all four.
3. *Why does the rules screen return a value?* `context.push<MessageRules>` waits
   for `context.pop(rules)`.
