-- enchat.pk migration 005: limit wrong connect-code guesses (SEC-12).
-- Run AFTER 004. Safe to run once.
--
-- A connect code has 10 characters (16^10 = about 1 000 000 000 000 options)
-- and lives 5 minutes. On top of that, one account may now make only 5 wrong
-- guesses in any 10 minutes. The 6th try is refused even with a right code.
--
-- Why a wrong code now RETURNS null instead of raising an error: an error
-- cancels the whole database step, and the record of the failed try would be
-- cancelled with it. Returning null lets us keep the record. The app treats
-- null exactly like the old "wrong, used or expired" error.

create table public.code_failures (
  id      bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  at      timestamptz not null default now()
);
create index code_failures_user_at on public.code_failures (user_id, at);

alter table public.code_failures enable row level security;
-- No policies and no grants: only the function below can touch this table.
revoke all on public.code_failures from public, anon, authenticated;

create or replace function public.redeem_connect_code(c text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  row_owner uuid;
  recent integer;
  lo uuid;
  hi uuid;
  conn uuid;
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  delete from public.code_failures
    where user_id = me and at < now() - interval '1 day';

  select count(*) into recent
  from public.code_failures
  where user_id = me and at > now() - interval '10 minutes';
  if recent >= 5 then
    raise exception 'too many wrong codes, wait 10 minutes'
      using errcode = 'P0003';
  end if;

  select owner_id into row_owner
  from public.connect_codes
  where code = upper(trim(c))
    and used_at is null
    and expires_at > now()
  for update;

  -- Wrong, used, expired and "my own code" all look the same (null).
  if row_owner is null or row_owner = me then
    insert into public.code_failures (user_id) values (me);
    return null;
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
