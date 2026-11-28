-- enchat.pk TST-05: "meet to connect" codes and the chat list.
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migration 003 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-05 PASSED: all 10 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  carol uuid := '00000000-0000-0000-0000-0000000000c3';
  my_code  text;
  my_code2 text;
  conn  uuid;
  conn2 uuid;
  n     integer;
  body  text;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}'),
    (carol, 'carol@test.local', '{"handle":"t_carol"}');

  -- ---- Alice shows a code
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  my_code := public.create_connect_code();
  if my_code !~ '^[0-9A-F]{10}$' then
    raise exception 'FAIL 1: code looks wrong: %', my_code;
  end if;
  raise notice 'PASS 1: a code has 10 letters/digits';

  -- nobody can read the codes table directly
  begin
    perform count(*) from public.connect_codes;
    raise exception 'FAIL 2: the app can read the codes table';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 2: the codes table is closed to the app';

  -- Alice cannot use her own code
  begin
    perform public.redeem_connect_code(my_code);
    raise exception 'FAIL 3: used own code';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 3: you cannot connect with yourself';

  -- A newer code replaces the older one
  my_code2 := public.create_connect_code();
  if my_code2 = my_code then raise exception 'FAIL 4: same code twice'; end if;

  -- ---- Bob scans the OLD code: refused. NEW code: works (any case, spaces)
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  begin
    perform public.redeem_connect_code(my_code);
    raise exception 'FAIL 4b: an old code still works';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 4: only the newest code works';

  conn := public.redeem_connect_code('  ' || lower(my_code2) || ' ');
  if conn is null then raise exception 'FAIL 5: Bob could not connect'; end if;
  raise notice 'PASS 5: Bob connects with Alice using her code';

  -- the code is now used up
  begin
    perform public.redeem_connect_code(my_code2);
    raise exception 'FAIL 6: used code worked again';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 6: a used code is dead';

  -- ---- an expired code is refused (clock moved by the owner of the DB)
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  my_code := public.create_connect_code();
  execute 'reset role';
  update public.connect_codes set expires_at = now() - interval '1 second'
    where connect_codes.code = my_code;
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  begin
    perform public.redeem_connect_code(my_code);
    raise exception 'FAIL 7: an expired code worked';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 7: an expired code is refused';

  -- ---- Chat list: Alice writes an open and a sealed message
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  -- (now() is frozen inside one transaction, so give the times by hand)
  insert into public.messages (connection_id, sender_id, body, created_at)
    values (conn, alice, 'first open', now() - interval '1 minute');
  insert into public.messages (connection_id, sender_id, body, sealed_until)
    values (conn, alice, 'sealed secret', now() + interval '1 day');

  -- Alice (sender) sees her newest message
  select last_body into body from public.my_conversations() where other_handle = 't_bob';
  if body is distinct from 'sealed secret' then
    raise exception 'FAIL 8: Alice''s list shows %', body;
  end if;

  -- Bob (receiver) sees only the open one: the sealed text must not leak
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  select last_body into body from public.my_conversations() where other_handle = 't_alice';
  if body is distinct from 'first open' then
    raise exception 'FAIL 9: Bob''s list shows %', body;
  end if;
  raise notice 'PASS 8-9: the chat list hides a sealed message from the receiver';

  -- ---- Carol (no connection) has an empty chat list; anon cannot call at all
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  select count(*) into n from public.my_conversations();
  if n <> 0 then raise exception 'FAIL 10: Carol sees % chats', n; end if;

  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
  execute 'set local role anon';
  begin
    perform public.create_connect_code();
    raise exception 'FAIL 10b: anon made a code';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.my_conversations();
    raise exception 'FAIL 10c: anon read a chat list';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 10: outsiders and visitors get nothing';

  execute 'reset role';
end;
$$;

rollback;

select 'TST-05 PASSED: all 10 checks ok (nothing was saved)' as result;
