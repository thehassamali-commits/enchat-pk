-- enchat.pk TST-10: delete my account (SEC-19, SEC-20).
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migrations 004 to 009 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-10 PASSED: all 5 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  code  text;
  conn  uuid;
  n integer;
  ok_body text := 'v1.' || repeat('B', 40);
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}');

  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  code := public.create_connect_code();
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  conn := public.redeem_connect_code(code);
  perform public.send_message(conn, ok_body);
  perform public.publish_public_key(repeat('A', 43) || '=');

  -- ---- 1: a path outside my folder is refused as a picture
  begin
    perform public.set_my_avatar(bob::text || '/avatar-1700000000000.jpg');
    raise exception 'FAIL 1: a path in Bob''s folder was accepted';
  exception when sqlstate '22023' then null;
  end;
  perform public.set_my_avatar(alice::text || '/avatar-1700000000000.jpg');
  raise notice 'PASS 1: a picture path must be inside my own folder';

  -- ---- 2: Alice deletes her account
  perform public.delete_my_account();
  execute 'reset role';

  select count(*) into n from auth.users where id = alice;
  if n <> 0 then raise exception 'FAIL 2: the login still exists'; end if;
  select count(*) into n from public.profiles where id = alice;
  if n <> 0 then raise exception 'FAIL 2: the profile still exists'; end if;
  raise notice 'PASS 2: login and profile are gone';

  -- ---- 3: her chat and messages are gone
  select count(*) into n from public.connections where id = conn;
  if n <> 0 then raise exception 'FAIL 3: the chat still exists'; end if;
  select count(*) into n from public.messages where connection_id = conn;
  if n <> 0 then raise exception 'FAIL 3: messages are still stored'; end if;
  raise notice 'PASS 3: the chat and every message are erased';

  -- ---- 4: her public key is gone
  select count(*) into n from public.public_keys where user_id = alice;
  if n <> 0 then raise exception 'FAIL 4: the public key remains'; end if;
  raise notice 'PASS 4: the public key is erased';

  -- ---- 5: Bob is untouched
  select count(*) into n from public.profiles where id = bob;
  if n <> 1 then raise exception 'FAIL 5: Bob was deleted too'; end if;
  raise notice 'PASS 5: other people are not affected';
end;
$$;

rollback;

select 'TST-10 PASSED: all 5 checks ok (nothing was saved)' as result;
