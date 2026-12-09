-- enchat.pk  migration 010: phone notifications (device tokens).
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001 to 009 first.
--
-- In plain words
--   * Each phone that wants notifications gives the database a "token" (an
--     address Firebase made for that phone). Only the person's OWN tokens are
--     stored under their name.
--   * If a different person logs in on the same phone, the token moves to
--     them, so notifications of the old account never reach that phone.
--   * The app cannot read this table. Only the server function that sends
--     notifications (service role) reads it.
--   * Notifications never contain message text: messages are end-to-end
--     encrypted, so the server cannot read them anyway.
--
-- Security notes
--   SEC-21  Device tokens are private (no app access), move to the newest
--           account on a phone, and disappear when the account is deleted.

create table public.device_tokens (
  token text primary key
    check (char_length(token) between 20 and 4096),
  user_id uuid not null references public.profiles (id) on delete cascade,
  platform text not null default 'android',
  updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens (user_id);

revoke all on public.device_tokens from anon, authenticated;
alter table public.device_tokens enable row level security;
-- No policies: only the functions below (and the service role) can use it.

create function public.register_device_token(p_token text)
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
  if p_token is null or char_length(p_token) not between 20 and 4096 then
    raise exception 'invalid token' using errcode = '22023';
  end if;
  insert into public.device_tokens (token, user_id)
  values (p_token, me)
  on conflict (token)
  do update set user_id = me, updated_at = now();
end;
$$;
revoke all on function public.register_device_token(text) from public, anon;
grant execute on function public.register_device_token(text) to authenticated;

create function public.remove_device_token(p_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  delete from public.device_tokens
    where token = p_token and user_id = auth.uid();
end;
$$;
revoke all on function public.remove_device_token(text) from public, anon;
grant execute on function public.remove_device_token(text) to authenticated;
