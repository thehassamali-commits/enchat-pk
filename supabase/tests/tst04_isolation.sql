-- enchat.pk TST-04: "user B cannot read user A's data".
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- It makes three fake people, then tries to break the rules.
--   * If every check passes, the last line shows one result row:
--       "TST-04 PASSED: all 13 checks ok (nothing was saved)"
--   * If a check fails, you get a red error that starts with "FAIL" and a
--     number, for example "FAIL 5: Bob sees 2 messages, expected 1".
-- Everything is rolled back at the end, so no fake people stay in your project.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  carol uuid := '00000000-0000-0000-0000-0000000000c3';
  conn  uuid;
  n     integer;
  hit   boolean;
begin
  -- ---- setup, as the database owner: three people (handles via trigger)
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}'),
    (carol, 'carol@test.local', '{"handle":"t_carol"}');

  -- ---- Alice connects with Bob and writes two messages
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';

  conn := public.connect_with_handle('t_bob');
  insert into public.messages (connection_id, sender_id, body)
    values (conn, alice, 'hello bob');
  insert into public.messages (connection_id, sender_id, body, sealed_until)
    values (conn, alice, 'sealed for tomorrow', now() + interval '1 day');
  raise notice 'PASS 1: Alice can connect with Bob and send messages';

  -- connecting twice gives the same connection (no duplicates)
  if public.connect_with_handle('t_bob') <> conn then
    raise exception 'FAIL 2: second connect made a different connection';
  end if;
  raise notice 'PASS 2: connecting twice gives the same connection';

  -- Alice cannot connect with herself or with a missing person
  begin
    perform public.connect_with_handle('t_alice');
    raise exception 'FAIL 3: connected with herself';
  exception when sqlstate '22023' then null;
  end;
  begin
    perform public.connect_with_handle('nobody_here');
    raise exception 'FAIL 3b: connected with a missing person';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 3: cannot connect with yourself or a missing person';

  -- Alice sees both of her own messages (sender sees own sealed message)
  select count(*) into n from public.messages;
  if n <> 2 then raise exception 'FAIL 4: Alice sees % messages, expected 2', n; end if;
  raise notice 'PASS 4: sender sees own messages, including the sealed one';

  -- ---- Bob: sees the open message, NOT the sealed one
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';

  select count(*) into n from public.messages;
  if n <> 1 then raise exception 'FAIL 5: Bob sees % messages, expected 1', n; end if;
  select exists (select 1 from public.messages where body = 'sealed for tomorrow') into hit;
  if hit then raise exception 'FAIL 5b: Bob can read a sealed message early'; end if;
  raise notice 'PASS 5: receiver sees the open message, the sealed one waits';

  -- Bob sees the connection and Alice's handle through my_connections()
  select count(*) into n from public.my_connections() where other_handle = 't_alice';
  if n <> 1 then raise exception 'FAIL 6: Bob cannot see Alice in his chat list'; end if;
  raise notice 'PASS 6: chat list shows the other person';

  -- Bob cannot pretend to be Alice
  begin
    insert into public.messages (connection_id, sender_id, body)
      values (conn, alice, 'forged by bob');
    raise exception 'FAIL 7: Bob sent a message as Alice';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 7: nobody can send as someone else';

  -- Bob cannot change or delete messages: the database refuses outright
  begin
    update public.messages set body = 'edited' where body = 'hello bob';
    raise exception 'FAIL 8: Bob edited a message';
  exception when insufficient_privilege then null;
  end;
  begin
    delete from public.messages;
    raise exception 'FAIL 8b: Bob deleted messages';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 8: messages cannot be edited or deleted from the app';

  -- Bob cannot set the server-owned open counter
  begin
    insert into public.messages (connection_id, sender_id, body, open_count)
      values (conn, bob, 'cheat', 5);
    raise exception 'FAIL 9: client set open_count';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 9: open_count cannot be set by the client';

  -- ---- Carol (not in the chat): sees and can do nothing
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';

  select count(*) into n from public.messages;
  if n <> 0 then raise exception 'FAIL 10: Carol reads % messages', n; end if;
  select count(*) into n from public.connections;
  if n <> 0 then raise exception 'FAIL 10b: Carol sees % connections', n; end if;
  select count(*) into n from public.my_connections();
  if n <> 0 then raise exception 'FAIL 10c: Carol has a chat list'; end if;
  raise notice 'PASS 10: an outsider sees no messages and no connections';

  begin
    insert into public.messages (connection_id, sender_id, body)
      values (conn, carol, 'carol barges in');
    raise exception 'FAIL 11: Carol wrote into someone else''s chat';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 11: an outsider cannot write into the chat';

  -- Carol cannot read other people's profiles (SEC-07)
  select count(*) into n from public.profiles where id <> carol;
  if n <> 0 then raise exception 'FAIL 12: Carol can read others'' profiles'; end if;
  raise notice 'PASS 12: profiles are private';

  -- ---- Not signed in at all (anon)
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
  execute 'set local role anon';
  begin
    perform count(*) from public.messages;
    raise exception 'FAIL 13: anon can touch messages';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 13: not-signed-in visitors have no access';

  execute 'reset role';
  raise notice 'ALL CHECKS PASSED (13 groups). Nothing was saved.';
end;
$$;

rollback;

select 'TST-04 PASSED: all 13 checks ok (nothing was saved)' as result;
