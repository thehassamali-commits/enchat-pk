-- enchat.pk TST-11: device tokens for notifications (SEC-21).
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migration 010 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-11 PASSED: all 5 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  tok   text := repeat('T', 40);
  n integer;
  owner uuid;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}');

  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';

  -- ---- 1: a too-short token is refused
  begin
    perform public.register_device_token('short');
    raise exception 'FAIL 1: a short token was accepted';
  exception when sqlstate '22023' then null;
  end;
  perform public.register_device_token(tok);
  raise notice 'PASS 1: bad tokens are refused, a good one is saved';

  -- ---- 2: the app cannot read the table
  begin
    perform 1 from public.device_tokens;
    raise exception 'FAIL 2: the app could read device tokens';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 2: the app cannot read the token table';

  -- ---- 3: Bob logs in on the same phone: the token moves to Bob
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  perform public.register_device_token(tok);
  execute 'reset role';
  select user_id into owner from public.device_tokens where token = tok;
  if owner <> bob then raise exception 'FAIL 3: the token did not move to Bob'; end if;
  raise notice 'PASS 3: a token belongs to the newest account on the phone';

  -- ---- 4: Alice cannot remove Bob's token
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  perform public.remove_device_token(tok);
  execute 'reset role';
  select count(*) into n from public.device_tokens where token = tok;
  if n <> 1 then raise exception 'FAIL 4: Alice removed Bob''s token'; end if;
  raise notice 'PASS 4: nobody can remove another person''s token';

  -- ---- 5: deleting the account removes the token
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  perform public.delete_my_account();
  execute 'reset role';
  select count(*) into n from public.device_tokens where token = tok;
  if n <> 0 then raise exception 'FAIL 5: the token stayed after account deletion'; end if;
  raise notice 'PASS 5: account deletion removes the token';
end;
$$;

rollback;

select 'TST-11 PASSED: all 5 checks ok (nothing was saved)' as result;
