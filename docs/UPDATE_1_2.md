# Version 1.2.0: what to do

1. Supabase > SQL Editor > New query > paste ALL of
   `supabase/migrations/006_delete_messages.sql` > Run. (Success, no rows.)
2. Test it: new query > paste ALL of `supabase/tests/tst08_delete_messages.sql` > Run.
   You must see: `TST-08 PASSED: all 6 checks ok (nothing was saved)`.
   Screenshot it into `docs/evidence/chunk6/` (security test SEC-16).
3. Install the app (see START_HERE.md) and try, with two phones or two accounts:
   - Swipe a message right > type > send: the answer shows a quote box.
   - Press and hold a message > Reply / Copy / Select all / Delete.
   - Delete for me: gone only on your phone.
   - Delete for everyone (only your own messages): your friend sees
     "This message was deleted".
   - Menu (three dots) > Clear chat.
   - Tune button: message rules. (Emojis: use your phone keyboard.)
4. Old phones that still run 1.1.0 keep working, but cannot show deleted
   notes until they update.
