-- enchat.pk TST-12: sign in with Google and choosing a handle (SEC-22).
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migration 011 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-12 PASSED: all 6 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  gina  uuid := '00000000-0000-0000-0000-0000000000c3';
  h text;
  ch boolean;
begin
  -- Alice signs up the normal way (handle in the sign up data).
  insert into auth.users (id, email, raw_user_meta_data)
  values (alice, 'alice@test.local', '{"handle":"t_alice"}');
  -- Gina comes from Google: no handle in her data.
  insert into auth.users (id, email, raw_user_meta_data)
  values (gina, 'gina@test.local', '{"full_name":"Gina G"}');

  -- ---- 1: a normal sign up keeps its handle, marked chosen
  select p.handle, p.handle_chosen into h, ch from public.profiles p where p.id = alice;
  if h <> 't_alice' or ch is not true then
    raise exception 'FAIL 1: normal sign up changed (% / %)', h, ch;
  end if;
  raise notice 'PASS 1: normal sign up keeps its handle';

  -- ---- 2: a Google account gets a valid temporary handle, not chosen
  select p.handle, p.handle_chosen into h, ch from public.profiles p where p.id = gina;
  if h is null or h !~ '^[a-z0-9_.]{3,20}$' or ch is not false then
    raise exception 'FAIL 2: Google account has handle % / chosen %', h, ch;
  end if;
  raise notice 'PASS 2: a Google account gets a temporary handle';

  perform set_config('request.jwt.claims', json_build_object('sub', gina)::text, true);
  execute 'set local role authenticated';

  -- ---- 3: my_handle() tells the app the handle is not chosen yet
  select m.chosen into ch from public.my_handle() m;
  if ch is not false then raise exception 'FAIL 3: my_handle says chosen'; end if;
  raise notice 'PASS 3: the app can see the handle is not chosen';

  -- ---- 4: a bad handle and a taken handle are refused
  begin
    perform public.set_my_handle('ab');
    raise exception 'FAIL 4: a 2 letter handle was accepted';
  exception when sqlstate '22023' then null;
  end;
  begin
    perform public.set_my_handle('t_alice');
    raise exception 'FAIL 4: a taken handle was accepted';
  exception when sqlstate '23505' then null;
  end;
  raise notice 'PASS 4: bad and taken handles are refused';

  -- ---- 5: a good handle is saved
  perform public.set_my_handle('Gina_Real');
  select m.handle, m.chosen into h, ch from public.my_handle() m;
  if h <> 'gina_real' or ch is not true then
    raise exception 'FAIL 5: handle not saved (% / %)', h, ch;
  end if;
  raise notice 'PASS 5: the chosen handle is saved';

  -- ---- 6: it works only once
  begin
    perform public.set_my_handle('another_one');
    raise exception 'FAIL 6: the handle was changed a second time';
  exception when sqlstate 'P0005' then null;
  end;
  raise notice 'PASS 6: the handle cannot be chosen twice';
end;
$$;

rollback;

select 'TST-12 PASSED: all 6 checks ok (nothing was saved)' as result;
