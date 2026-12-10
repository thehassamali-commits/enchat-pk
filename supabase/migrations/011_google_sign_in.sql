-- enchat.pk  migration 011: sign in with Google.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001 to 010 first.
--
-- In plain words
--   * A person who signs in with Google has no handle yet. The database gives
--     them a temporary one (like user3fa9c1d2) and marks it "not chosen".
--   * The app then shows "Choose your handle". set_my_handle() saves the real
--     one. It works ONCE per account, only for accounts that have not chosen.
--   * Everyone who already has an account keeps their handle (chosen = true).
--
-- Security notes
--   SEC-22  Google accounts get a unique temporary handle from the server;
--           the handle can be chosen only once, and is checked here (format,
--           not taken), not only in the app.

alter table public.profiles
  add column handle_chosen boolean not null default true;

-- New version of the trigger: no handle in the sign up data = Google.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  h text := lower(nullif(trim(new.raw_user_meta_data ->> 'handle'), ''));
  chosen boolean := true;
begin
  if h is null then
    chosen := false;
    loop
      h := 'user' || substr(md5(random()::text || new.id::text
                                || clock_timestamp()::text), 1, 8);
      exit when not exists (select 1 from public.profiles p where p.handle = h);
    end loop;
  end if;
  insert into public.profiles (id, handle, handle_chosen)
  values (new.id, h, chosen);
  return new;
end;
$$;

-- My handle, and whether I picked it myself.
create function public.my_handle()
returns table (handle text, chosen boolean)
language sql
security definer
set search_path = public
stable
as $$
  select p.handle, p.handle_chosen
  from public.profiles p
  where p.id = auth.uid();
$$;

revoke all on function public.my_handle() from public, anon;
grant execute on function public.my_handle() to authenticated;

-- Choose my handle (only once, only if I have not chosen yet).
create function public.set_my_handle(h text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  v text := lower(trim(coalesce(h, '')));
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  if v !~ '^[a-z0-9_.]{3,20}$' then
    raise exception 'invalid handle' using errcode = '22023';
  end if;
  if exists (select 1 from public.profiles p where p.handle = v and p.id <> me) then
    raise exception 'handle taken' using errcode = '23505';
  end if;
  update public.profiles
     set handle = v, handle_chosen = true
   where id = me and handle_chosen = false;
  if not found then
    raise exception 'handle already chosen' using errcode = 'P0005';
  end if;
end;
$$;

revoke all on function public.set_my_handle(text) from public, anon;
grant execute on function public.set_my_handle(text) to authenticated;
