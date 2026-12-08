-- enchat.pk  migration 009: delete my account for good.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001 to 008 first.
--
-- In plain words
--   delete_my_account() erases the person who calls it: the login, the
--   profile, the public key, their connections, ALL messages in those chats
--   (for both people), friend requests, hidden-message marks and codes.
--   Everything else is removed by "on delete cascade" rules already in the
--   tables. The app deletes the profile picture file first (the database is
--   not allowed to delete storage files directly).
--
-- Security notes
--   SEC-20  A person can delete only their own account; nobody else's.

create function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  delete from auth.users where id = me;
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
