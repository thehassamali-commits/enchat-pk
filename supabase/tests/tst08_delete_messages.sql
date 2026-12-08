-- enchat.pk TST-08: deleting messages (SEC-16).
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migrations 004 and 006 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-08 PASSED: all 6 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  carol uuid := '00000000-0000-0000-0000-0000000000c3';
  code  text;
  conn  uuid;
  ok_body text := 'v1.' || repeat('B', 40);
  m_alice uuid;
  m_bob uuid;
  n integer;
  r record;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}'),
    (carol, 'carol@test.local', '{"handle":"t_carol"}');

  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  code := public.create_connect_code();
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  conn := public.redeem_connect_code(code);

  select message_id into m_alice from public.send_message(conn, ok_body);
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  select message_id into m_bob from public.send_message(conn, ok_body);

  -- ---- 1: Bob hides Alice's message for himself only
  perform public.hide_messages(conn, array[m_alice]);
  select count(*) into n from public.fetch_messages(conn) where message_id = m_alice;
  if n <> 0 then raise exception 'FAIL 1: Bob still sees the message he hid'; end if;
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  select count(*) into n from public.fetch_messages(conn) where message_id = m_alice;
  if n <> 1 then raise exception 'FAIL 1: Alice lost a message Bob only hid for himself'; end if;
  raise notice 'PASS 1: delete for me hides it only for me';

  -- ---- 2: Alice cannot erase Bob's message for everyone
  n := public.delete_messages_for_everyone(conn, array[m_bob]);
  if n <> 0 then raise exception 'FAIL 2: Alice erased a message she did not send'; end if;
  raise notice 'PASS 2: only the sender can delete for everyone';

  -- ---- 3: Alice erases her own message for everyone
  n := public.delete_messages_for_everyone(conn, array[m_alice]);
  if n <> 1 then raise exception 'FAIL 3: own message was not erased'; end if;
  execute 'reset role';
  select count(*) into n from public.messages
    where id = m_alice and body is null and deleted_at is not null;
  if n <> 1 then raise exception 'FAIL 4: the text is still in the table'; end if;
  raise notice 'PASS 3-4: delete for everyone erases the text in the table';

  -- ---- 5: Carol (not in the chat) cannot do anything
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  begin
    perform public.clear_chat(conn);
    raise exception 'FAIL 5: an outsider cleared the chat';
  exception when sqlstate 'P0002' then null;
  end;
  begin
    perform public.hide_messages(conn, array[m_bob]);
    raise exception 'FAIL 5: an outsider hid a message';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 5: an outsider cannot delete or hide anything';

  -- ---- 6: Bob clears the chat; Alice still has hers
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  perform public.clear_chat(conn);
  select count(*) into n from public.fetch_messages(conn);
  if n <> 0 then raise exception 'FAIL 6: Bob still sees messages after clearing'; end if;
  raise notice 'PASS 6: clear chat hides everything for me';

  execute 'reset role';
end;
$$;

rollback;

select 'TST-08 PASSED: all 6 checks ok (nothing was saved)' as result;
