# Fawad: Chunk 2 (Nov 25-26): Rules panel and Safety code

**What I did**
- Rules panel: disappear after reading, open limit (1, 2, 3, 5, 10), sealed until
  (presets or a date and time picker), a plain-words summary, Apply returns the rules.
- Safety code: `SafetyCode.between` makes 60 digits in 12 groups from two handles
  (sorted, so both phones show the same code); screen with verified / mismatch banners.
- Tests, including a router test for the rules screen.

**Why**
- Rules are for ONE message only; the chat clears them after sending.
- Both people get the same code because the handles are sorted first.

**Honest limit:** the code comes from handles, not encryption keys, and the
screen says "Demo code".

**Likely viva questions**
1. *How do both phones get the same code?* Sort the two handles, then hash.
2. *Why `if (!mounted) return;` after a picker?* The screen may have closed while
   we waited.
3. *How does the chat receive the rules?* `await context.push<MessageRules>(...)`
   receives what `context.pop(rules)` returns.
