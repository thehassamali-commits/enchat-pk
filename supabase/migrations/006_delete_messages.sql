-- enchat.pk  migration 006: delete messages.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001 to 005 first.
--
-- In plain words
--   * "Delete for me" hides a message only for the person who asked.
--   * "Delete for everyone" erases a message I SENT: the scrambled text is
--     removed from the database for both people. Only the sender can do it.
--   * "Clear chat" hides everything in a chat for me.
--   The app still cannot touch the messages table. It calls these functions.
--
-- Security notes
--   SEC-16  Only the sender can erase a message for everybody (checked here,
--           not in the app).
--   SEC-07  The messages table stays closed to the app roles.

alter table public.messages add column deleted_at timestamptz;

create table public.message_hidden (
  message_id uuid not null references public.messages (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  hidden_at timestamptz not null default now(),
  primary key (message_id, user_id)
);

revoke all on public.message_hidden from anon, authenticated;
alter table public.message_hidden enable row level security;
-- No policies: only the functions below can use this table.

-- ---------------------------------------------------- delete for me
create function public.hide_messages(p_conn uuid, p_ids uuid[])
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
  if not public.is_member(p_conn) then
    raise exception 'not available' using errcode = 'P0002';
  end if;
  insert into public.message_hidden (message_id, user_id)
  select m.id, me
  from public.messages m
  where m.connection_id = p_conn
    and m.id = any (coalesce(p_ids, '{}'::uuid[]))
  on conflict do nothing;
end;
$$;

revoke all on function public.hide_messages(uuid, uuid[]) from public, anon;
grant execute on function public.hide_messages(uuid, uuid[]) to authenticated;

-- ---------------------------------------------------- clear the chat
create function public.clear_chat(p_conn uuid)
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
  if not public.is_member(p_conn) then
    raise exception 'not available' using errcode = 'P0002';
  end if;
  insert into public.message_hidden (message_id, user_id)
  select m.id, me
  from public.messages m
  where m.connection_id = p_conn
  on conflict do nothing;
end;
$$;

revoke all on function public.clear_chat(uuid) from public, anon;
grant execute on function public.clear_chat(uuid) to authenticated;

-- ------------------------------------------------ delete for everyone
-- Only messages I sent. The text is erased; a note stays so both people see
-- "This message was deleted".
create function public.delete_messages_for_everyone(p_conn uuid, p_ids uuid[])
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  n integer;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  if not public.is_member(p_conn) then
    raise exception 'not available' using errcode = 'P0002';
  end if;
  update public.messages
    set body = null, gone_at = coalesce(gone_at, now()), deleted_at = now()
    where connection_id = p_conn
      and sender_id = me
      and deleted_at is null
      and id = any (coalesce(p_ids, '{}'::uuid[]));
  get diagnostics n = row_count;
  return n;
end;
$$;

revoke all on function public.delete_messages_for_everyone(uuid, uuid[]) from public, anon;
grant execute on function public.delete_messages_for_everyone(uuid, uuid[]) to authenticated;

-- --------------------------------------- fetch_messages (new version)
-- Same as before, plus: messages I hid are left out, and `deleted` says the
-- sender erased it.
drop function public.fetch_messages(uuid);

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
  needs_open boolean,
  deleted boolean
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
          and (m.disappear_after_reading or m.open_limit is not null)),
         (m.deleted_at is not null)
  from public.messages m
  where m.connection_id = p_conn
    and public.is_member(p_conn)
    and (
      m.sender_id = auth.uid()
      or m.sealed_until is null
      or m.sealed_until <= now()
    )
    and not exists (
      select 1 from public.message_hidden h
      where h.message_id = m.id and h.user_id = auth.uid()
    )
  order by m.created_at, m.id;
$$;

revoke all on function public.fetch_messages(uuid) from public, anon;
grant execute on function public.fetch_messages(uuid) to authenticated;
