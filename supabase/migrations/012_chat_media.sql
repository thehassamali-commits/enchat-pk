-- enchat.pk  migration 012: pictures and voice notes in chats.
-- Run once in Supabase: SQL Editor > New query > paste > Run.
-- Run 001 to 011 first.
--
-- What it adds, in plain words
--   1. A PRIVATE Storage bucket called chat-media. Nothing in it is public.
--   2. Every file in it is already scrambled on the phone (AES-256-GCM, a new
--      key per file). The key is inside the encrypted message, never on the
--      server. So even with full access to the bucket nobody can open a file.
--   3. Storage rules (row level security on storage.objects):
--        * file path is  <chat id>/<sender id>/<random>.bin  (3 parts only)
--        * only the two people of that chat can READ a file
--        * only the sender can UPLOAD or REMOVE a file in their own folder
--        * the bucket accepts only "application/octet-stream" (scrambled
--          bytes) and at most 5 MB per file
--   4. The message text itself is unchanged: a picture or voice note is an
--      ordinary encrypted message, so sealed time, open limit and "disappear
--      after reading" keep working. When the server erases such a message the
--      key is erased with it, so the stored file can never be opened again.
--
-- Security notes
--   SEC-23  Attachments are end-to-end encrypted before upload.
--   SEC-24  Only members of a chat can read its files; only the sender writes.

-- ----------------------------------------------------------------- bucket
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-media', 'chat-media', false, 5242880,
        array['application/octet-stream'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- ------------------------------------------------------- path check helper
-- true when p_name looks like <chat uuid>/<sender uuid>/<name> and the caller
-- is a member of that chat. With p_sender_only the caller must also be the
-- sender named in the path. Never raises an error (a bad path is just false).
create or replace function public.media_path_ok(
  p_name text,
  p_sender_only boolean
)
returns boolean
language plpgsql
security definer
set search_path = public
stable
as $$
declare
  parts text[];
  uuid_pattern constant text :=
    '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
begin
  if p_name is null or auth.uid() is null then
    return false;
  end if;
  parts := string_to_array(p_name, '/');
  if array_length(parts, 1) is distinct from 3 then
    return false;
  end if;
  if parts[1] !~ uuid_pattern or parts[2] !~ uuid_pattern then
    return false;
  end if;
  if parts[3] !~ '^[0-9a-f]{32}\.bin$' then
    return false;
  end if;
  if not public.is_member(parts[1]::uuid) then
    return false;
  end if;
  if p_sender_only and parts[2] <> auth.uid()::text then
    return false;
  end if;
  return true;
end;
$$;

revoke all on function public.media_path_ok(text, boolean) from public, anon;
grant execute on function public.media_path_ok(text, boolean) to authenticated;

-- --------------------------------------------------------------- policies
drop policy if exists "chat media: members read" on storage.objects;
drop policy if exists "chat media: sender uploads" on storage.objects;
drop policy if exists "chat media: sender removes" on storage.objects;

create policy "chat media: members read"
  on storage.objects for select to authenticated
  using (bucket_id = 'chat-media' and public.media_path_ok(name, false));

create policy "chat media: sender uploads"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'chat-media' and public.media_path_ok(name, true));

create policy "chat media: sender removes"
  on storage.objects for delete to authenticated
  using (bucket_id = 'chat-media' and public.media_path_ok(name, true));
-- No update policy: a file can never be replaced after it was uploaded.
