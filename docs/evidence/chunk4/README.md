# Evidence for Chunk 4

| File | What it shows |
| --- | --- |
| 004_encryption_and_rules.png | Migration 004 ran in Supabase |
| 005_code_guess_limit.png | Migration 005 ran in Supabase |
| tst04_isolation.png | TST-04 (isolation) passed |
| tst05_connect_codes.png | TST-05 (connect codes) passed |
| tst06_encryption_and_rules.png | TST-06 (encryption and rules) passed |
| tst07_code_guess_limit.png | TST-07 (code guess limit) passed |
| 01-supabase-ciphertext.png | The messages table in Supabase: `body` starts with `v1.` and is unreadable |
| 02-chat-both-phones-A.jpg, 02-chat-both-phones-B.jpg | The same chat on phone A and phone B |
| 04-opens-left.jpg | After one open: "1 open left" |
| 05-gone.jpg | After the limit: "This message disappeared" |
| 06-safety-code-both.jpg | Both phones show the same safety code digits |

The "Tap to open" screenshot (03) and the key-changed warning (07) were not taken;
both behaviours are covered by the automated tests (`chat_open_test.dart`,
`safety_code_real_test.dart`).
