-- enchat.pk TST-04: "user B cannot read user A's data" (version for chunk 4).
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migration 004 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-04 PASSED: all 14 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.
-- Three fake people: Alice and Bob are connected, Carol is a stranger.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  carol uuid := '00000000-0000-0000-0000-0000000000c3';
  code  text;
  conn  uuid;
  msg_open uuid;
  msg_sealed uuid;
  ok_body text := 'v1.' || repeat('A', 40);
  n     integer;
  b     text;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}'),
    (carol, 'carol@test.local', '{"handle":"t_carol"}');

  -- ---- Bob shows a code, Alice redeems it (meet to connect)
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  code := public.create_connect_code();
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  conn := public.redeem_connect_code(code);

  -- ---- Alice sends an open message and a sealed one
  select message_id into msg_open from public.send_message(conn, ok_body);
  select message_id into msg_sealed
    from public.send_message(conn, ok_body, false, null, now() + interval '1 day');
  raise notice 'PASS 1: Alice connects with Bob and sends two encrypted messages';

  -- plain text is refused by the server
  begin
    perform public.send_message(conn, 'hello in plain text');
    raise exception 'FAIL 2: the server accepted plain text';
  exception when sqlstate '22023' then null;
  end;
  raise notice 'PASS 2: the server refuses messages that are not encrypted';

  -- Alice sees both of her own messages, text included
  select count(*) into n from public.fetch_messages(conn) where body is not null;
  if n <> 2 then raise exception 'FAIL 3: Alice sees % texts, expected 2', n; end if;
  raise notice 'PASS 3: the sender sees her own messages, including the sealed one';

  -- ---- Bob sees the open message only; the sealed one stays hidden
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  select count(*) into n from public.fetch_messages(conn);
  if n <> 1 then raise exception 'FAIL 4: Bob sees % messages, expected 1', n; end if;
  begin
    perform public.open_message(msg_sealed);
    raise exception 'FAIL 4b: Bob opened a sealed message early';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 4: the receiver cannot see or open a sealed message early';

  select count(*) into n from public.my_conversations() where other_handle = 't_alice' and has_messages;
  if n <> 1 then raise exception 'FAIL 5: Bob''s chat list is wrong'; end if;
  raise notice 'PASS 5: the chat list shows the other person';

  -- ---- Bob cannot touch the tables directly any more
  begin
    perform count(*) from public.messages;
    raise exception 'FAIL 6: Bob can read the messages table';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.messages (connection_id, sender_id, body)
      values (conn, alice, ok_body);
    raise exception 'FAIL 6b: Bob wrote into the messages table';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.messages set body = null;
    raise exception 'FAIL 6c: Bob edited messages';
  exception when insufficient_privilege then null;
  end;
  begin
    delete from public.messages;
    raise exception 'FAIL 6d: Bob deleted messages';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 6: the messages table is closed to the app';

  begin
    perform count(*) from public.public_keys;
    raise exception 'FAIL 7: Bob can read the keys table';
  exception when insufficient_privilege then null;
  end;
  begin
    perform count(*) from public.connect_codes;
    raise exception 'FAIL 7b: Bob can read the codes table';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 7: the keys and codes tables are closed to the app';

  -- ---- Carol (stranger)
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';

  select count(*) into n from public.fetch_messages(conn);
  if n <> 0 then raise exception 'FAIL 8: Carol reads % messages', n; end if;
  raise notice 'PASS 8: a stranger reads no messages';

  begin
    perform public.send_message(conn, ok_body);
    raise exception 'FAIL 9: Carol wrote into someone else''s chat';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 9: a stranger cannot write into the chat';

  begin
    perform public.open_message(msg_open);
    raise exception 'FAIL 10: Carol opened someone else''s message';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 10: a stranger cannot open a message';

  begin
    perform public.peer_public_key(conn);
    raise exception 'FAIL 11: Carol read a key of a chat she is not in';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 11: a stranger cannot ask for the chat keys';

  select count(*) into n from public.my_conversations();
  if n <> 0 then raise exception 'FAIL 12: Carol has a chat list'; end if;
  select count(*) into n from public.connections;
  if n <> 0 then raise exception 'FAIL 12b: Carol sees connections'; end if;
  select count(*) into n from public.profiles where id <> carol;
  if n <> 0 then raise exception 'FAIL 12c: Carol can read others'' profiles'; end if;
  raise notice 'PASS 12: a stranger sees no chats, connections or profiles';

  -- ---- Not signed in at all (anon)
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
  execute 'set local role anon';
  begin
    perform public.fetch_messages(conn);
    raise exception 'FAIL 13: anon fetched messages';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.send_message(conn, ok_body);
    raise exception 'FAIL 13b: anon sent a message';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.open_message(msg_open);
    raise exception 'FAIL 13c: anon opened a message';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.peer_public_key(conn);
    raise exception 'FAIL 13d: anon asked for a key';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 13: not-signed-in visitors have no access';

  -- ---- the server never returns text for a stranger or gone message
  execute 'reset role';
  select count(*) into n from public.messages where body !~ '^v1\.';
  if n <> 0 then raise exception 'FAIL 14: a message in the table is not encrypted'; end if;
  raise notice 'PASS 14: every stored message has the encrypted format';

  execute 'reset role';
end;
$$;

rollback;

select 'TST-04 PASSED: all 14 checks ok (nothing was saved)' as result;
