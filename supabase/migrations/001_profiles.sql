-- enchat.pk  migration 001: profiles (one row per user) + handle check.
-- Run this once in Supabase: SQL Editor > New query > paste > Run.
-- Security notes (SEC-07): row level security is ON, and a user can only
-- read or change their OWN row.

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  handle text not null unique
    check (handle ~ '^[a-z0-9_.]{3,20}$'),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "read own profile"
  on public.profiles for select to authenticated
  using (id = auth.uid());

create policy "update own profile"
  on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- No insert policy on purpose: the profile row is created by the trigger
-- below, so a user cannot invent profiles for other people.

create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, handle)
  values (new.id, lower(new.raw_user_meta_data ->> 'handle'));
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Lets the sign up screen ask "is this handle free?" without exposing the table.
create function public.handle_available(h text)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select not exists (select 1 from public.profiles where handle = lower(h));
$$;

revoke all on function public.handle_available(text) from public;
grant execute on function public.handle_available(text) to anon, authenticated;
