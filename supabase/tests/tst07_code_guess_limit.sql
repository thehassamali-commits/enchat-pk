-- enchat.pk TST-07: limit on wrong connect-code guesses (SEC-12).
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migrations 003, 004 and 005 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-07 PASSED: all 7 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  carol uuid := '00000000-0000-0000-0000-0000000000c3';
  bob_code   text;
  carol_code text;
  r uuid;
  i integer;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}'),
    (carol, 'carol@test.local', '{"handle":"t_carol"}');

  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  bob_code := public.create_connect_code();

  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  carol_code := public.create_connect_code();

  -- ---- Alice guesses wrong 5 times
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  for i in 1..5 loop
    r := public.redeem_connect_code('ZZZZZZZZZ' || i);
    if r is not null then
      raise exception 'FAIL 1: a wrong code returned a connection';
    end if;
  end loop;
  raise notice 'PASS 1: wrong codes return nothing (same answer as before)';

  -- ---- the 6th try is refused, even with a RIGHT code
  begin
    r := public.redeem_connect_code(bob_code);
    raise exception 'FAIL 2: a right code worked after 5 wrong guesses';
  exception when sqlstate 'P0003' then null;
  end;
  raise notice 'PASS 2: after 5 wrong guesses even a right code is refused';

  -- ---- somebody else is not affected
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  r := public.redeem_connect_code(bob_code);
  if r is null then
    raise exception 'FAIL 3: another person was blocked too';
  end if;
  raise notice 'PASS 3: the limit is per person';

  -- ---- the failure table is closed to the app
  begin
    perform count(*) from public.code_failures;
    raise exception 'FAIL 4: the app can read the failures table';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 4: the failures table is closed to the app';

  -- ---- after the 10 minutes pass Alice can try again
  execute 'reset role';
  update public.code_failures set at = now() - interval '11 minutes';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  r := public.redeem_connect_code(carol_code);
  if r is null then
    raise exception 'FAIL 5: still blocked after the wait';
  end if;
  raise notice 'PASS 5: the block ends after 10 minutes';

  -- ---- a signed-out visitor cannot call it
  execute 'reset role';
  execute 'set local role anon';
  begin
    perform public.redeem_connect_code('AAAAAAAAAA');
    raise exception 'FAIL 6: anon can call redeem';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 6: a signed-out visitor cannot call it';

  -- ---- own code is a failure too (same null answer)
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  carol_code := public.create_connect_code();
  if public.redeem_connect_code(carol_code) is not null then
    raise exception 'FAIL 7: used own code';
  end if;
  raise notice 'PASS 7: your own code gives the same empty answer';
end;
$$;

select 'TST-07 PASSED: all 7 checks ok (nothing was saved)' as result;
rollback;
