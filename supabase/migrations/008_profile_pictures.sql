-- enchat.pk  migration 008: profile pictures.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001 to 007 first.
--
-- In plain words
--   * Pictures live in a storage bucket called "avatars". Each person can
--     only write inside their OWN folder (their user id).
--   * The bucket is public-read, so other people's phones can show the
--     picture. File names contain a random user id and a time number.
--   * Only small JPEG files (up to 1 MB) are accepted; the app shrinks the
--     picture to 512 pixels before uploading.
--   * The Chats list now also returns each friend's picture.
--
-- Security notes
--   SEC-19  A person can write, replace and delete only files in their own
--           folder (checked by the database, not by the app).

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 1048576, array['image/jpeg'])
on conflict (id) do update
  set public = true,
      file_size_limit = 1048576,
      allowed_mime_types = array['image/jpeg'];

create policy "avatars: write only in my own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "avatars: replace only my own files"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "avatars: delete only my own files"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "avatars: list only my own files"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- --------------------------------------------- remember my picture's path
-- p_path is null to remove the picture.
create function public.set_my_avatar(p_path text)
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
  if p_path is not null
     and p_path !~ ('^' || me::text || '/avatar-[0-9]{10,14}\.jpg$') then
    raise exception 'invalid path' using errcode = '22023';
  end if;
  update public.profiles set avatar_path = p_path where id = me;
end;
$$;
revoke all on function public.set_my_avatar(text) from public, anon;
grant execute on function public.set_my_avatar(text) to authenticated;

create function public.my_avatar()
returns text
language sql
security definer
set search_path = public
stable
as $$
  select p.avatar_path from public.profiles p where p.id = auth.uid();
$$;
revoke all on function public.my_avatar() from public, anon;
grant execute on function public.my_avatar() to authenticated;

-- ------------------------------------------------ Chats list + pictures
drop function public.my_conversations();

create function public.my_conversations()
returns table (
  id uuid,
  other_handle text,
  last_at timestamptz,
  has_messages boolean,
  created_at timestamptz,
  other_avatar text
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
         c.created_at,
         p.avatar_path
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
