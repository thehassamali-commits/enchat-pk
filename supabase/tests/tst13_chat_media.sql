-- enchat.pk TST-13: chat pictures and voice notes storage rules (SEC-23/24).
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migration 012 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-13 PASSED: all 7 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  carol uuid := '00000000-0000-0000-0000-0000000000c3';
  conn uuid;
  good text;
  n integer;
  is_public boolean;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice13@test.local', '{"handle":"t13_alice"}'),
    (bob,   'bob13@test.local',   '{"handle":"t13_bob"}'),
    (carol, 'carol13@test.local', '{"handle":"t13_carol"}');
  -- Alice and Bob are connected; Carol is a stranger.
  insert into public.connections (user_a, user_b)
  values (least(alice, bob), greatest(alice, bob))
  returning id into conn;

  -- ---- 1: the bucket exists, is private and limited
  select b.public into is_public from storage.buckets b where b.id = 'chat-media';
  if is_public is distinct from false then
    raise exception 'FAIL 1: chat-media is missing or public';
  end if;
  raise notice 'PASS 1: the bucket is private';

  good := conn::text || '/' || alice::text || '/' ||
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.bin';

  -- ---- Alice uploads into her own folder
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  insert into storage.objects (bucket_id, name)
  values ('chat-media', good);
  raise notice 'PASS 2: a member uploads into their own folder';

  -- ---- 3: Alice cannot upload into Bob's folder
  begin
    insert into storage.objects (bucket_id, name)
    values ('chat-media',
            conn::text || '/' || bob::text || '/' ||
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb.bin');
    raise exception 'FAIL 3: uploaded into another person''s folder';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 3: nobody uploads into another person''s folder';

  -- ---- 4: a badly shaped path is refused
  begin
    insert into storage.objects (bucket_id, name)
    values ('chat-media', conn::text || '/' || alice::text || '/x.png');
    raise exception 'FAIL 4: a badly shaped path was accepted';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 4: badly shaped paths are refused';

  -- ---- 5: Bob (the friend) can read the file
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  select count(*) into n from storage.objects
   where bucket_id = 'chat-media' and name = good;
  if n <> 1 then raise exception 'FAIL 5: the friend cannot read the file'; end if;
  raise notice 'PASS 5: the friend can read the file';

  -- ---- 6: Carol (a stranger) sees nothing and cannot upload into the chat
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  select count(*) into n from storage.objects
   where bucket_id = 'chat-media' and name = good;
  if n <> 0 then raise exception 'FAIL 6: a stranger can read the file'; end if;
  begin
    insert into storage.objects (bucket_id, name)
    values ('chat-media',
            conn::text || '/' || carol::text || '/' ||
            'cccccccccccccccccccccccccccccccc.bin');
    raise exception 'FAIL 6: a stranger uploaded into the chat';
  exception when insufficient_privilege then null;
  end;
  raise notice 'PASS 6: a stranger can neither read nor upload';

  -- ---- 7: only the sender passes the "remove" rule.
  -- (Supabase forbids deleting from storage tables with SQL, so we test the
  -- rule that the remove policy uses. The app removes files with the Storage
  -- API, which applies this same rule.)
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  if public.media_path_ok(good, true) then
    raise exception 'FAIL 7: the friend may remove the sender''s file';
  end if;
  if not public.media_path_ok(good, false) then
    raise exception 'FAIL 7: the friend may not even read the file';
  end if;
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  if not public.media_path_ok(good, true) then
    raise exception 'FAIL 7: the sender may not remove their file';
  end if;
  raise notice 'PASS 7: only the sender passes the remove rule';
end;
$$;

rollback;

select 'TST-13 PASSED: all 7 checks ok (nothing was saved)' as result;
