-- enchat.pk TST-09: find people and friend requests (SEC-17, SEC-18).
-- HOW TO RUN: Supabase > SQL Editor > New query > paste ALL of this > Run.
-- Run migrations 004, 006 and 007 first. Everything is rolled back at the end.
--   * Pass: one result row "TST-09 PASSED: all 10 checks ok (nothing was saved)"
--   * Fail: a red error starting with "FAIL" and a number.

begin;

do $$
declare
  alice uuid := '00000000-0000-0000-0000-0000000000a1';
  bob   uuid := '00000000-0000-0000-0000-0000000000b2';
  carol uuid := '00000000-0000-0000-0000-0000000000c3';
  rid uuid;
  conn uuid;
  n integer;
  t text;
  i integer;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (alice, 'alice@test.local', '{"handle":"t_alice"}'),
    (bob,   'bob@test.local',   '{"handle":"t_bob"}'),
    (carol, 'carol@test.local', '{"handle":"t_carol"}');

  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';

  -- ---- 1: search by exact email and by start of handle
  select count(*) into n from public.search_users('bob@test.local');
  if n <> 1 then raise exception 'FAIL 1: email search found % people', n; end if;
  select count(*) into n from public.search_users('t_b');
  if n <> 1 then raise exception 'FAIL 1: handle search found % people', n; end if;
  raise notice 'PASS 1: search by exact email and by handle works';

  -- ---- 2: a partial email, a short handle and myself find nobody
  select count(*) into n from public.search_users('bob@test');
  if n <> 0 then raise exception 'FAIL 2: a partial email found someone'; end if;
  select count(*) into n from public.search_users('t_');
  if n <> 0 then raise exception 'FAIL 2: a 2-letter handle found someone'; end if;
  select count(*) into n from public.search_users('alice@test.local');
  if n <> 0 then raise exception 'FAIL 2: I found myself'; end if;
  raise notice 'PASS 2: partial emails, tiny handles and myself return nothing';

  -- ---- 3: Carol switches "Let people find me" off
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  perform public.set_discoverable(false);
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  select count(*) into n from public.search_users('carol@test.local');
  if n <> 0 then raise exception 'FAIL 3: hidden person found by email'; end if;
  select count(*) into n from public.search_users('t_carol');
  if n <> 0 then raise exception 'FAIL 3: hidden person found by handle'; end if;
  begin
    perform public.send_friend_request(carol);
    raise exception 'FAIL 3: a request reached a hidden person';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 3: "Let people find me" off hides a person everywhere';

  -- ---- 4: sending a request does NOT create a chat
  t := public.send_friend_request(bob);
  if t <> 'requested' then raise exception 'FAIL 4: got %', t; end if;
  select count(*) into n from public.my_conversations();
  if n <> 0 then raise exception 'FAIL 4: a chat exists before accepting'; end if;
  if (select relation from public.search_users('t_bob')) <> 'sent' then
    raise exception 'FAIL 4: relation should be sent';
  end if;
  raise notice 'PASS 4: a request alone creates no chat';

  -- ---- 5: Bob sees it, Carol (outsider) cannot answer it
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  select request_id into rid from public.my_friend_requests() where incoming;
  if rid is null then raise exception 'FAIL 5: Bob does not see the request'; end if;
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  begin
    perform public.respond_friend_request(rid, true);
    raise exception 'FAIL 5: an outsider accepted a request';
  exception when sqlstate 'P0002' then null;
  end;
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  begin
    perform public.respond_friend_request(rid, true);
    raise exception 'FAIL 5: the sender accepted their own request';
  exception when sqlstate 'P0002' then null;
  end;
  raise notice 'PASS 5: only the receiver can answer a request';

  -- ---- 6: Bob accepts: a chat exists for both
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  conn := public.respond_friend_request(rid, true);
  if conn is null then raise exception 'FAIL 6: no chat after accepting'; end if;
  select count(*) into n from public.my_conversations();
  if n <> 1 then raise exception 'FAIL 6: Bob sees % chats', n; end if;
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  select count(*) into n from public.my_conversations();
  if n <> 1 then raise exception 'FAIL 6: Alice sees % chats', n; end if;
  if public.send_friend_request(bob) <> 'friends' then
    raise exception 'FAIL 6: friends were not recognised';
  end if;
  raise notice 'PASS 6: accepting creates the chat for both';

  -- ---- 7: a decline blocks a new request for a day
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  perform public.set_discoverable(true);
  t := public.send_friend_request(alice);
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  select request_id into rid from public.my_friend_requests() where incoming;
  if public.respond_friend_request(rid, false) is not null then
    raise exception 'FAIL 7: a decline returned a chat';
  end if;
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  begin
    perform public.send_friend_request(alice);
    raise exception 'FAIL 7: a declined person asked again at once';
  exception when sqlstate 'P0004' then null;
  end;
  raise notice 'PASS 7: a declined request cannot be repeated for a day';

  -- ---- 8: if they both ask, it connects at once
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', bob)::text, true);
  execute 'set local role authenticated';
  t := public.send_friend_request(carol);
  if t <> 'requested' then raise exception 'FAIL 8: got %', t; end if;
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', carol)::text, true);
  execute 'set local role authenticated';
  t := public.send_friend_request(bob);
  if t <> 'connected' then raise exception 'FAIL 8: got %', t; end if;
  raise notice 'PASS 8: two requests towards each other connect at once';

  -- ---- 9: cancel my own request
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', alice)::text, true);
  execute 'set local role authenticated';
  t := public.send_friend_request(carol);
  if t <> 'requested' then raise exception 'FAIL 9: got %', t; end if;
  select request_id into rid from public.my_friend_requests() where not incoming;
  if rid is null then raise exception 'FAIL 9: my open request is not listed'; end if;
  perform public.cancel_friend_request(rid);
  select count(*) into n from public.my_friend_requests() where not incoming;
  if n <> 0 then raise exception 'FAIL 9: the request was not cancelled'; end if;
  raise notice 'PASS 9: I can take back my own request';

  -- ---- 10: after 30 searches in 10 minutes, more are refused
  -- (Alice already searched about 8 times above, so it stops before 40.)
  n := 0;
  begin
    for i in 1..40 loop
      perform public.search_users('t_bob');
      n := n + 1;
    end loop;
    raise exception 'FAIL 10: search was never rate limited';
  exception when sqlstate 'P0003' then null;
  end;
  if n < 15 or n > 30 then
    raise exception 'FAIL 10: the limit started after % extra searches', n;
  end if;
  raise notice 'PASS 10: searching is rate limited (after % more)', n;

  execute 'reset role';
end;
$$;

rollback;

select 'TST-09 PASSED: all 10 checks ok (nothing was saved)' as result;
