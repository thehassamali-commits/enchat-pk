-- enchat.pk  migration 004: end-to-end encryption support + message rules
-- enforced by the server.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001, 002 and 003 first.
--
-- What changes, in plain words
--   1. Messages are stored as ENCRYPTED text. The phones encrypt and decrypt.
--      The server only ever sees the scrambled text, so it cannot read chats.
--      The server also refuses any text that does not have the encrypted
--      format ("v1." + scrambled text).
--   2. The app can no longer touch the messages table at all. It can only call
--      four functions: send_message, fetch_messages, open_message and
--      my_conversations. Every rule is checked inside those functions.
--   3. "Disappear after reading" and "open limit" are now REAL. The receiver
--      does not get the scrambled text of such a message until they open it.
--      Each open is counted by the server. When the limit is reached (or after
--      the first open for "disappear"), the server erases the text for
--      everybody and keeps only a note that the message is gone.
--   4. Each person publishes a PUBLIC key. The private key never leaves the
--      phone. The public key is what the other phone needs to lock a message.
--
-- Security notes
--   SEC-14  Messages are end-to-end encrypted (keys live only on the phones).
--   SEC-15  Message rules are enforced by the server, not by the app.
--   SEC-07  The messages table has no access for the app roles at all.

-- ------------------------------------------------------------ public keys
create table public.public_keys (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  -- 32 bytes in base64 is always 43 letters followed by one "=".
  public_key text not null check (public_key ~ '^[A-Za-z0-9+/]{43}=$'),
  updated_at timestamptz not null default now()
);

revoke all on public.public_keys from anon, authenticated;
alter table public.public_keys enable row level security;
-- No policies: only the functions below can use this table.

-- ----------------------------------------------- messages: new shape
alter table public.messages alter column body drop not null;
alter table public.messages add column gone_at timestamptz;
alter table public.messages drop constraint messages_body_check;
-- Either the text is there, or the message is gone (text erased).
alter table public.messages add constraint messages_body_state check (
  (body is null and gone_at is not null)
  or (body is not null and gone_at is null
      and char_length(body) between 1 and 20000)
);

-- Close the table completely. The app uses functions from now on.
revoke all on public.messages from anon, authenticated;
drop policy "members read messages (sealed ones wait)" on public.messages;
drop policy "members send messages as themselves" on public.messages;
-- (RLS stays ON with no policy: even a future careless grant shows no rows.)

-- ---------------------------------------------------- publish my key
create function public.publish_public_key(p_key text)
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
  if p_key is null or p_key !~ '^[A-Za-z0-9+/]{43}=$' then
    raise exception 'invalid public key' using errcode = '22023';
  end if;
  insert into public.public_keys (user_id, public_key)
  values (me, p_key)
  on conflict (user_id)
  do update set public_key = excluded.public_key, updated_at = now();
end;
$$;

revoke all on function public.publish_public_key(text) from public, anon;
grant execute on function public.publish_public_key(text) to authenticated;

-- ------------------------------------------- the other person's key
-- Only a member of the connection can ask. Returns null if the other person
-- has not published a key yet.
create function public.peer_public_key(p_conn uuid)
returns text
language plpgsql
security definer
set search_path = public
stable
as $$
declare
  me uuid := auth.uid();
  other uuid;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  select case when c.user_a = me then c.user_b else c.user_a end
    into other
  from public.connections c
  where c.id = p_conn and me in (c.user_a, c.user_b);
  if other is null then
    raise exception 'not available' using errcode = 'P0002';
  end if;
  return (select k.public_key from public.public_keys k where k.user_id = other);
end;
$$;

revoke all on function public.peer_public_key(uuid) from public, anon;
grant execute on function public.peer_public_key(uuid) to authenticated;

-- ------------------------------------------------------- send a message
create function public.send_message(
  p_conn uuid,
  p_body text,
  p_disappear boolean default false,
  p_open_limit integer default null,
  p_sealed_until timestamptz default null
)
returns table (message_id uuid, sent_at timestamptz)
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
  if not public.is_member(p_conn) then
    raise exception 'not available' using errcode = 'P0002';
  end if;
  -- Only the encrypted format is accepted: "v1." and scrambled text.
  if p_body is null
     or p_body !~ '^v1\.[A-Za-z0-9_-]{39,}$'
     or char_length(p_body) > 20000 then
    raise exception 'message must be encrypted' using errcode = '22023';
  end if;
  return query
    insert into public.messages
      (connection_id, sender_id, body,
       disappear_after_reading, open_limit, sealed_until)
    values
      (p_conn, me, p_body,
       coalesce(p_disappear, false), p_open_limit, p_sealed_until)
    returning public.messages.id, public.messages.created_at;
end;
$$;

revoke all on function public.send_message(uuid, text, boolean, integer, timestamptz) from public, anon;
grant execute on function public.send_message(uuid, text, boolean, integer, timestamptz) to authenticated;

-- ------------------------------------------------- read a chat (list)
-- What I am allowed to see, oldest first:
--   * my own messages (text shown, until they are gone)
--   * the other person's messages, but NOT sealed ones before their time
--   * if a message has an open limit or "disappear", its text is NOT sent
--     here: needs_open is true and the phone must call open_message()
--   * gone messages: no text, gone_at is set
create function public.fetch_messages(p_conn uuid)
returns table (
  message_id uuid,
  sender_id uuid,
  body text,
  disappear_after_reading boolean,
  open_limit integer,
  sealed_until timestamptz,
  open_count integer,
  gone_at timestamptz,
  created_at timestamptz,
  from_me boolean,
  needs_open boolean
)
language sql
security definer
set search_path = public
stable
as $$
  select m.id,
         m.sender_id,
         case
           when m.gone_at is not null then null
           when m.sender_id = auth.uid() then m.body
           when m.disappear_after_reading or m.open_limit is not null then null
           else m.body
         end,
         m.disappear_after_reading,
         m.open_limit,
         m.sealed_until,
         m.open_count,
         m.gone_at,
         m.created_at,
         (m.sender_id = auth.uid()),
         (m.sender_id <> auth.uid()
          and m.gone_at is null
          and (m.disappear_after_reading or m.open_limit is not null))
  from public.messages m
  where m.connection_id = p_conn
    and public.is_member(p_conn)
    and (
      m.sender_id = auth.uid()
      or m.sealed_until is null
      or m.sealed_until <= now()
    )
  order by m.created_at, m.id;
$$;

revoke all on function public.fetch_messages(uuid) from public, anon;
grant execute on function public.fetch_messages(uuid) to authenticated;

-- ----------------------------------------------- open one message
-- Only the RECEIVER can open. Counts the open. Erases the text when it is the
-- last allowed open. Every refusal gives the same answer.
create function public.open_message(p_msg uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  m public.messages%rowtype;
  new_count integer;
  result text;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  select * into m from public.messages where id = p_msg for update;

  if not found
     or not public.is_member(m.connection_id)
     or m.sender_id = me
     or m.gone_at is not null
     or (m.sealed_until is not null and m.sealed_until > now()) then
    raise exception 'message not available' using errcode = 'P0002';
  end if;

  -- A normal message has nothing to count.
  if not m.disappear_after_reading and m.open_limit is null then
    return m.body;
  end if;

  result := m.body;
  new_count := m.open_count + 1;

  if m.disappear_after_reading
     or (m.open_limit is not null and new_count >= m.open_limit) then
    update public.messages
      set open_count = new_count, body = null, gone_at = now()
      where id = p_msg;
  else
    update public.messages
      set open_count = new_count
      where id = p_msg;
  end if;

  return result;
end;
$$;

revoke all on function public.open_message(uuid) from public, anon;
grant execute on function public.open_message(uuid) to authenticated;

-- ------------------------------------------------------ the Chats list
-- The list no longer shows message text (the server cannot read it any more).
drop function public.my_conversations();

create function public.my_conversations()
returns table (
  id uuid,
  other_handle text,
  last_at timestamptz,
  has_messages boolean,
  created_at timestamptz
)
language sql
security definer
set search_path = public
stable
as $$
  select c.id,
         p.handle,
         coalesce(m.created_at, c.created_at),
         (m.created_at is not null),
         c.created_at
  from public.connections c
  join public.profiles p
    on p.id = case when c.user_a = auth.uid() then c.user_b else c.user_a end
  left join lateral (
    select mm.created_at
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
