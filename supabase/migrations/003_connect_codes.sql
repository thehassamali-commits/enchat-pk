-- enchat.pk  migration 003: "meet to connect" codes + the chat list.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001 and 002 first.
--
-- Security notes
--   SEC-08  Connecting needs a one-time code that the other person shows you
--           in person. A code works ONCE, for 5 minutes, and never for its
--           owner. Typing someone's handle can no longer connect you.
--   The old connect_with_handle() from migration 002 is switched OFF for the
--   app, because it let anybody connect with anybody who guessed a handle.
--   The connect_codes table is locked: the app can only use the two
--   functions below, never read the table.
--   Chunk 6 adds attempt limits against code guessing (SEC-12).

-- ----------------------------------------------------- close the old door
revoke execute on function public.connect_with_handle(text)
  from public, anon, authenticated;

-- Supabase hands every new function to the "anon" (not signed in) role
-- automatically, and "revoke ... from public" does NOT remove that. So the
-- older helper functions from 002 are closed for anon here, by name.
revoke execute on function public.is_member(uuid) from anon;
revoke execute on function public.my_connections() from anon;

-- ------------------------------------------------------------------ table
create table public.connect_codes (
  code text primary key,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

revoke all on public.connect_codes from anon, authenticated;
alter table public.connect_codes enable row level security;
-- No policies on purpose: RLS is on and nothing is allowed. Only the
-- security definer functions below can touch this table.

-- ------------------------------------------------------ make a code (Show)
-- Returns a fresh 10 character code. Any older unused code of mine is
-- removed, so only the newest code works.
create function public.create_connect_code()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  new_code text;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  delete from public.connect_codes where owner_id = me and used_at is null;
  -- gen_random_uuid() is cryptographically random; take 10 hex characters.
  new_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));
  insert into public.connect_codes (code, owner_id, expires_at)
  values (new_code, me, now() + interval '5 minutes');
  return new_code;
end;
$$;

revoke all on function public.create_connect_code() from public, anon;
grant execute on function public.create_connect_code() to authenticated;

-- ------------------------------------------------------ use a code (Scan)
-- Returns the connection id. Every kind of failure gives the SAME message,
-- so nobody can learn whether a code exists, expired, or is someone's own.
create function public.redeem_connect_code(c text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  row_owner uuid;
  lo uuid;
  hi uuid;
  conn uuid;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  select owner_id into row_owner
  from public.connect_codes
  where code = upper(trim(c))
    and used_at is null
    and expires_at > now()
  for update;

  if row_owner is null or row_owner = me then
    raise exception 'invalid or expired code' using errcode = 'P0002';
  end if;

  update public.connect_codes
    set used_at = now()
    where code = upper(trim(c));

  lo := least(me, row_owner);
  hi := greatest(me, row_owner);
  insert into public.connections (user_a, user_b)
  values (lo, hi)
  on conflict (user_a, user_b) do nothing;
  select id into conn from public.connections
    where user_a = lo and user_b = hi;
  return conn;
end;
$$;

revoke all on function public.redeem_connect_code(text) from public, anon;
grant execute on function public.redeem_connect_code(text) to authenticated;

-- ------------------------------------------------------- the Chats list
-- One row per connection with the newest message I am ALLOWED to see.
-- A sealed message from the other person stays hidden until its time, the
-- same rule as the messages table policy.
create function public.my_conversations()
returns table (
  id uuid,
  other_handle text,
  last_body text,
  last_at timestamptz,
  created_at timestamptz
)
language sql
security definer
set search_path = public
stable
as $$
  select c.id,
         p.handle,
         m.body,
         m.created_at,
         c.created_at
  from public.connections c
  join public.profiles p
    on p.id = case when c.user_a = auth.uid() then c.user_b else c.user_a end
  left join lateral (
    select mm.body, mm.created_at
    from public.messages mm
    where mm.connection_id = c.id
      and (
        mm.sender_id = auth.uid()
        or mm.sealed_until is null
        or mm.sealed_until <= now()
      )
    order by mm.created_at desc
    limit 1
  ) m on true
  where auth.uid() in (c.user_a, c.user_b)
  order by coalesce(m.created_at, c.created_at) desc;
$$;

revoke all on function public.my_conversations() from public, anon;
grant execute on function public.my_conversations() to authenticated;
