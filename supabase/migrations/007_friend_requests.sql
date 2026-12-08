-- enchat.pk  migration 007: find people + friend requests.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001 to 006 first.
--
-- In plain words
--   * A person can be found by handle (start of the handle, 3 letters or more)
--     or by their exact email. People can switch "Let people find me" off.
--   * Finding someone does NOT start a chat. You send a friend request. The
--     chat exists only after the other person accepts.
--   * Searching is limited (30 searches per 10 minutes) so nobody can scan
--     the whole user list.
--   * The app cannot read the tables. It calls the functions below.
--
-- Security notes
--   SEC-17  Search is rate limited and never shows people who switched
--           "Let people find me" off. Emails are matched exactly, never
--           listed, and never returned.
--   SEC-18  A chat starts only after an accepted request (or a QR code).
--   SEC-07  New tables are closed to the app roles.

alter table public.profiles
  add column discoverable boolean not null default true;
alter table public.profiles
  add column avatar_path text
  check (avatar_path is null
         or avatar_path ~ '^[0-9a-f-]{36}/avatar-[0-9]{10,14}\.jpg$');

create table public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  from_id uuid not null references public.profiles (id) on delete cascade,
  to_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  constraint friend_requests_not_self check (from_id <> to_id),
  constraint friend_requests_unique unique (from_id, to_id)
);
create index friend_requests_to_idx on public.friend_requests (to_id, status);

revoke all on public.friend_requests from anon, authenticated;
alter table public.friend_requests enable row level security;
-- No policies: only the functions below can use this table.

create table public.search_log (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  at timestamptz not null default now()
);
create index search_log_user_at on public.search_log (user_id, at);
revoke all on public.search_log from anon, authenticated;
alter table public.search_log enable row level security;

-- --------------------------------------------- how two people are related
create function public.relation_between(a uuid, b uuid)
returns text
language sql
security definer
set search_path = public
stable
as $$
  select case
    when exists (select 1 from public.connections c
                 where c.user_a = least(a, b) and c.user_b = greatest(a, b))
      then 'friends'
    when exists (select 1 from public.friend_requests r
                 where r.from_id = a and r.to_id = b and r.status = 'pending')
      then 'sent'
    when exists (select 1 from public.friend_requests r
                 where r.from_id = b and r.to_id = a and r.status = 'pending')
      then 'received'
    else 'none'
  end;
$$;
revoke all on function public.relation_between(uuid, uuid) from public, anon, authenticated;

-- --------------------------------------------------------------- search
create function public.search_users(p_query text)
returns table (
  found_id uuid,
  found_handle text,
  found_avatar text,
  relation text
)
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  q text := lower(trim(coalesce(p_query, '')));
  recent integer;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  delete from public.search_log s
    where s.user_id = me and s.at < now() - interval '1 day';
  select count(*) into recent from public.search_log s
    where s.user_id = me and s.at > now() - interval '10 minutes';
  if recent >= 30 then
    raise exception 'too many searches, wait a few minutes'
      using errcode = 'P0003';
  end if;
  insert into public.search_log (user_id) values (me);

  if position('@' in q) > 1 then
    -- An email: exact match only, and at most one person.
    if q !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
      return;
    end if;
    return query
      select p.id, p.handle, p.avatar_path, public.relation_between(me, p.id)
      from auth.users u
      join public.profiles p on p.id = u.id
      where lower(u.email) = q and p.id <> me and p.discoverable
      limit 1;
  else
    q := ltrim(q, '@');
    if char_length(q) < 3 or q !~ '^[a-z0-9_.]+$' then
      return;
    end if;
    return query
      select p.id, p.handle, p.avatar_path, public.relation_between(me, p.id)
      from public.profiles p
      where p.id <> me
        and p.discoverable
        and left(p.handle, char_length(q)) = q
      order by (p.handle = q) desc, p.handle
      limit 10;
  end if;
end;
$$;
revoke all on function public.search_users(text) from public, anon;
grant execute on function public.search_users(text) to authenticated;

-- ------------------------------------------------------ send a request
-- Returns: 'requested', 'connected' (they had already asked me: now friends)
-- or 'friends' (already friends).
create function public.send_friend_request(p_user uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  r public.friend_requests%rowtype;
  pending_sent integer;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  if p_user is null or p_user = me
     or not exists (select 1 from public.profiles where id = p_user) then
    raise exception 'not available' using errcode = 'P0002';
  end if;

  if public.relation_between(me, p_user) = 'friends' then
    return 'friends';
  end if;

  -- They already asked me: accept it.
  select * into r from public.friend_requests
    where from_id = p_user and to_id = me and status = 'pending'
    for update;
  if found then
    update public.friend_requests
      set status = 'accepted', responded_at = now() where id = r.id;
    insert into public.connections (user_a, user_b)
    values (least(me, p_user), greatest(me, p_user))
    on conflict (user_a, user_b) do nothing;
    return 'connected';
  end if;

  if not (select p.discoverable from public.profiles p where p.id = p_user) then
    raise exception 'not available' using errcode = 'P0002';
  end if;

  select count(*) into pending_sent from public.friend_requests
    where from_id = me and status = 'pending';
  if pending_sent >= 30 then
    raise exception 'too many open requests' using errcode = 'P0005';
  end if;

  select * into r from public.friend_requests
    where from_id = me and to_id = p_user for update;
  if found then
    if r.status = 'pending' then
      return 'requested';
    end if;
    if r.status = 'declined' and r.responded_at > now() - interval '1 day' then
      raise exception 'not now' using errcode = 'P0004';
    end if;
    update public.friend_requests
      set status = 'pending', created_at = now(), responded_at = null
      where id = r.id;
  else
    insert into public.friend_requests (from_id, to_id) values (me, p_user);
  end if;
  return 'requested';
end;
$$;
revoke all on function public.send_friend_request(uuid) from public, anon;
grant execute on function public.send_friend_request(uuid) to authenticated;

-- ------------------------------------------------ my open requests (both)
create function public.my_friend_requests()
returns table (
  request_id uuid,
  other_id uuid,
  other_handle text,
  other_avatar text,
  incoming boolean,
  created_at timestamptz
)
language sql
security definer
set search_path = public
stable
as $$
  select r.id,
         p.id,
         p.handle,
         p.avatar_path,
         (r.to_id = auth.uid()),
         r.created_at
  from public.friend_requests r
  join public.profiles p
    on p.id = case when r.to_id = auth.uid() then r.from_id else r.to_id end
  where r.status = 'pending'
    and auth.uid() in (r.from_id, r.to_id)
  order by r.created_at desc;
$$;
revoke all on function public.my_friend_requests() from public, anon;
grant execute on function public.my_friend_requests() to authenticated;

-- ------------------------------------------------ accept or decline
-- Only the person who RECEIVED the request. Returns the new chat's id when
-- accepted, otherwise null.
create function public.respond_friend_request(p_id uuid, p_accept boolean)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  r public.friend_requests%rowtype;
  conn uuid;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  select * into r from public.friend_requests
    where id = p_id and to_id = me and status = 'pending'
    for update;
  if not found then
    raise exception 'not available' using errcode = 'P0002';
  end if;

  if coalesce(p_accept, false) then
    update public.friend_requests
      set status = 'accepted', responded_at = now() where id = r.id;
    insert into public.connections (user_a, user_b)
    values (least(me, r.from_id), greatest(me, r.from_id))
    on conflict (user_a, user_b) do nothing;
    select c.id into conn from public.connections c
      where c.user_a = least(me, r.from_id)
        and c.user_b = greatest(me, r.from_id);
    return conn;
  end if;

  update public.friend_requests
    set status = 'declined', responded_at = now() where id = r.id;
  return null;
end;
$$;
revoke all on function public.respond_friend_request(uuid, boolean) from public, anon;
grant execute on function public.respond_friend_request(uuid, boolean) to authenticated;

-- ------------------------------------------------ take back my request
create function public.cancel_friend_request(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  delete from public.friend_requests
    where id = p_id and from_id = me and status = 'pending';
end;
$$;
revoke all on function public.cancel_friend_request(uuid) from public, anon;
grant execute on function public.cancel_friend_request(uuid) to authenticated;

-- ------------------------------------------- "Let people find me" switch
create function public.set_discoverable(p_on boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  update public.profiles
    set discoverable = coalesce(p_on, true) where id = auth.uid();
end;
$$;
revoke all on function public.set_discoverable(boolean) from public, anon;
grant execute on function public.set_discoverable(boolean) to authenticated;

create function public.am_i_discoverable()
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select coalesce(
    (select p.discoverable from public.profiles p where p.id = auth.uid()),
    true);
$$;
revoke all on function public.am_i_discoverable() from public, anon;
grant execute on function public.am_i_discoverable() to authenticated;
