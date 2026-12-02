-- enchat.pk TST-06: public keys and message rules enforced by the server.
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migration 004 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-06 PASSED: all 12 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  carol uuid := '00000000-0000-0000-0000-0000000000c3';
  code  text;
  conn  uuid;
  m_disappear uuid;
  m_limit uuid;
  m_sealed uuid;
  m_plain uuid;
  ok_body text := 'v1.' || repeat('B', 40);
  key_a text := repeat('A', 43) || '=';
  key_b text := repeat('B', 43) || '=';
  n integer;
  t text;
  r record;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}'),
    (carol, 'carol@test.local', '{"handle":"t_carol"}');

  -- Bob shows a code, Alice redeems it.
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  code := public.create_connect_code();
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  conn := public.redeem_connect_code(code);

  -- ---- 1-3: public keys
  begin
    perform public.publish_public_key('not a key');
    raise exception 'FAIL 1: a bad key was accepted';
  exception when sqlstate '22023' then null;
  end;
  perform public.publish_public_key(key_a);
  raise notice 'PASS 1: a malformed public key is refused, a good one is saved';

  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  t := public.peer_public_key(conn);
  if t is distinct from key_a then raise exception 'FAIL 2: Bob got key %', t; end if;
  perform public.publish_public_key(key_b);
  raise notice 'PASS 2: Bob can fetch Alice''s public key';

  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  if public.peer_public_key(conn) is distinct from key_b then
    raise exception 'FAIL 3: Alice did not get Bob''s key';
  end if;
  -- A key can be replaced (new phone). Bob's phone will warn about it.
  perform public.publish_public_key(repeat('C', 43) || '=');
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  if public.peer_public_key(conn) <> repeat('C', 43) || '=' then
    raise exception 'FAIL 3b: a replaced key is not visible';
  end if;
  raise notice 'PASS 3: a replaced key is visible to the other phone (it will warn)';

  -- ---- Alice sends the four kinds of message
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  select message_id into m_plain    from public.send_message(conn, ok_body);
  select message_id into m_disappear from public.send_message(conn, ok_body, true);
  select message_id into m_limit    from public.send_message(conn, ok_body, false, 2);
  select message_id into m_sealed   from public.send_message(conn, ok_body, false, null, now() + interval '1 hour');

  begin
    perform public.send_message(conn, ok_body, false, 0);
    raise exception 'FAIL 4: open limit 0 accepted';
  exception when check_violation then null;
  end;
  begin
    perform public.send_message(conn, ok_body, false, 101);
    raise exception 'FAIL 4b: open limit 101 accepted';
  exception when check_violation then null;
  end;
  begin
    perform public.send_message(conn, 'v1.short');
    raise exception 'FAIL 4c: a too-short encrypted text was accepted';
  exception when sqlstate '22023' then null;
  end;
  raise notice 'PASS 4: limits and format are checked by the server';

  -- the sender can never "open" her own message
  begin
    perform public.open_message(m_disappear);
    raise exception 'FAIL 5: the sender opened her own message';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 5: the sender cannot use open_message on her own message';

  -- ---- Bob: what he sees before opening
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';

  select count(*) into n from public.fetch_messages(conn);
  if n <> 3 then raise exception 'FAIL 6: Bob sees % messages, expected 3 (sealed hidden)', n; end if;

  select * into r from public.fetch_messages(conn) where message_id = m_plain;
  if r.body is null or r.needs_open then raise exception 'FAIL 6b: a plain message should come with its text'; end if;
  select * into r from public.fetch_messages(conn) where message_id = m_disappear;
  if r.body is not null or not r.needs_open then raise exception 'FAIL 6c: a disappearing message must wait for open'; end if;
  select * into r from public.fetch_messages(conn) where message_id = m_limit;
  if r.body is not null or not r.needs_open then raise exception 'FAIL 6d: a limited message must wait for open'; end if;
  raise notice 'PASS 6: messages with rules come WITHOUT their text until opened';

  -- ---- disappear after reading: one open, then gone
  t := public.open_message(m_disappear);
  if t is distinct from ok_body then raise exception 'FAIL 7: open returned the wrong text'; end if;
  begin
    perform public.open_message(m_disappear);
    raise exception 'FAIL 7b: a disappearing message opened twice';
  exception when sqlstate 'P0002' then null;
  end;
  select * into r from public.fetch_messages(conn) where message_id = m_disappear;
  if r.gone_at is null or r.body is not null then raise exception 'FAIL 7c: not marked gone'; end if;
  raise notice 'PASS 7: "disappear after reading" works: one open, then it is gone';

  -- ---- open limit 2: two opens, third refused
  perform public.open_message(m_limit);
  select * into r from public.fetch_messages(conn) where message_id = m_limit;
  if r.gone_at is not null or r.open_count <> 1 then raise exception 'FAIL 8: after the first open the message must still exist'; end if;
  perform public.open_message(m_limit);
  begin
    perform public.open_message(m_limit);
    raise exception 'FAIL 8b: a third open worked with limit 2';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 8: the open limit is counted by the server';

  -- ---- the plain message can be opened any number of times (nothing to count)
  perform public.open_message(m_plain);
  perform public.open_message(m_plain);
  raise notice 'PASS 9: a plain message is not counted';

  -- ---- Alice's view after the messages are gone: text erased for everybody
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  select * into r from public.fetch_messages(conn) where message_id = m_disappear;
  if r.body is not null or r.gone_at is null then raise exception 'FAIL 10: the sender still sees a gone message'; end if;
  select * into r from public.fetch_messages(conn) where message_id = m_sealed;
  if r.body is null then raise exception 'FAIL 10b: the sender cannot see her own sealed message'; end if;
  raise notice 'PASS 10: gone messages are erased for the sender too; own sealed one stays';

  -- ---- sealed message: hidden, then visible when its time has come
  execute 'reset role';
  update public.messages set sealed_until = now() - interval '1 second' where id = m_sealed;
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  select count(*) into n from public.fetch_messages(conn) where message_id = m_sealed;
  if n <> 1 then raise exception 'FAIL 11: a sealed message did not appear after its time'; end if;
  raise notice 'PASS 11: a sealed message appears when its time has come';

  -- ---- the stored text is erased in the table itself
  execute 'reset role';
  select count(*) into n from public.messages
    where id in (m_disappear) and (body is not null or gone_at is null);
  if n <> 0 then raise exception 'FAIL 12: the text was not erased in the table'; end if;
  raise notice 'PASS 12: the text is really erased in the database';

  execute 'reset role';
end;
$$;

rollback;

select 'TST-06 PASSED: all 12 checks ok (nothing was saved)' as result;
