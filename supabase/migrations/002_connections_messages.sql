-- enchat.pk  migration 002: connections + messages with row level security.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001_profiles.sql first.
--
-- Security notes
--   SEC-07  Row level security is ON for both tables.
--   TST-04  A person who is not in a connection can neither read nor write
--           its messages (proved by supabase/tests/tst04_isolation.sql).
--   The "sealed until" rule is enforced HERE, on the server: the receiver's
--   phone never gets a sealed message before its time, even if the app is
--   modified.
--   Chunk 4 will replace the plain `body` column with encrypted text, so the
--   server will not be able to read messages at all.

-- ---------------------------------------------------------------- tables

create table public.connections (
  id uuid primary key default gen_random_uuid(),
  user_a uuid not null references public.profiles (id) on delete cascade,
  user_b uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  -- Always store the smaller id first, so (A,B) and (B,A) are the same pair.
  constraint connections_ordered check (user_a < user_b),
  constraint connections_unique_pair unique (user_a, user_b)
);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  connection_id uuid not null
    references public.connections (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(body) between 1 and 4000),
  -- Rules chosen by the sender for THIS message.
  disappear_after_reading boolean not null default false,
  open_limit integer check (open_limit between 1 and 100),
  sealed_until timestamptz,
  -- Filled in by the server later (Chunk 4), never by the client.
  open_count integer not null default 0,
  created_at timestamptz not null default now()
);

create index messages_connection_created_idx
  on public.messages (connection_id, created_at);

-- ------------------------------------------------------ least privilege
-- The API roles get only what they need. (Row level security still decides
-- WHICH rows.) Nobody can update or delete messages from the app.
revoke all on public.connections from anon, authenticated;
revoke all on public.messages from anon, authenticated;
grant select on public.connections to authenticated;
grant select, insert on public.messages to authenticated;

alter table public.connections enable row level security;
alter table public.messages enable row level security;

-- ---------------------------------------------------- helper (membership)
-- security definer so the policy can look at connections without recursion.
create function public.is_member(conn uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.connections c
    where c.id = conn
      and auth.uid() in (c.user_a, c.user_b)
  );
$$;

revoke all on function public.is_member(uuid) from public;
grant execute on function public.is_member(uuid) to authenticated;

-- --------------------------------------------------------------- policies

create policy "members read their connections"
  on public.connections for select to authenticated
  using (auth.uid() in (user_a, user_b));
-- No insert/update/delete policy: connections are made only by the
-- connect_with_handle() function below.

create policy "members read messages (sealed ones wait)"
  on public.messages for select to authenticated
  using (
    public.is_member(connection_id)
    and (
      sender_id = auth.uid()          -- the sender always sees their own
      or sealed_until is null
      or sealed_until <= now()        -- the receiver sees it only after the time
    )
  );

create policy "members send messages as themselves"
  on public.messages for insert to authenticated
  with check (
    sender_id = auth.uid()
    and public.is_member(connection_id)
    and open_count = 0
  );
-- No update/delete policy: opening and disappearing are done by server
-- functions in Chunk 4.

-- -------------------------------------------------------------- functions

-- Make a connection with another person by handle (Chunk 3 will call this
-- after a QR scan). Returns the connection id (existing or new).
create function public.connect_with_handle(h text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  other uuid;
  lo uuid;
  hi uuid;
  conn uuid;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  select id into other from public.profiles where handle = lower(h);
  if other is null then
    raise exception 'no such person' using errcode = 'P0002';
  end if;
  if other = me then
    raise exception 'cannot connect with yourself' using errcode = '22023';
  end if;
  lo := least(me, other);
  hi := greatest(me, other);
  insert into public.connections (user_a, user_b)
  values (lo, hi)
  on conflict (user_a, user_b) do nothing;
  select id into conn from public.connections
    where user_a = lo and user_b = hi;
  return conn;
end;
$$;

revoke all on function public.connect_with_handle(text) from public;
grant execute on function public.connect_with_handle(text) to authenticated;

-- The chat list: my connections with the OTHER person's handle.
-- (profiles are private, so this function is the only way to see it.)
create function public.my_connections()
returns table (
  id uuid,
  other_id uuid,
  other_handle text,
  created_at timestamptz
)
language sql
security definer
set search_path = public
stable
as $$
  select c.id,
         p.id,
         p.handle,
         c.created_at
  from public.connections c
  join public.profiles p
    on p.id = case when c.user_a = auth.uid() then c.user_b else c.user_a end
  where auth.uid() in (c.user_a, c.user_b)
  order by c.created_at desc;
$$;

revoke all on function public.my_connections() from public;
grant execute on function public.my_connections() to authenticated;
