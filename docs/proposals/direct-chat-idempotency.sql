-- PROPOSAL ONLY: do not apply until the Supabase migration history is reconciled.
-- Adds an atomic, authenticated direct-chat opener. Existing chat rows/messages
-- are retained; existing two-member chats are reused where possible.
--
-- Deployment note:
-- Keep the private schema out of the exposed Data API schemas. Invoke this
-- function from a trusted Edge Function that forwards/verifies the caller JWT,
-- or review an explicitly approved RPC exposure strategy before enabling clients.

create schema if not exists private;

alter table public.chats
  add column if not exists direct_key text;

create unique index if not exists chats_direct_key_unique
  on public.chats (direct_key)
  where direct_key is not null;

create or replace function private.open_direct_chat(p_other_user_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_key text;
  v_chat_id uuid;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;

  if p_other_user_id is null or p_other_user_id = v_user_id then
    raise exception 'A different user is required' using errcode = '22023';
  end if;

  if not exists (
    select 1 from public.profiles p where p.id = p_other_user_id
  ) then
    raise exception 'Recipient does not exist' using errcode = '22023';
  end if;

  v_key := least(v_user_id::text, p_other_user_id::text)
           || ':' ||
           greatest(v_user_id::text, p_other_user_id::text);

  -- Serialize concurrent opens for the same unordered user pair.
  perform pg_advisory_xact_lock(hashtextextended(v_key, 0));

  select c.id
    into v_chat_id
  from public.chats c
  where c.direct_key = v_key
  limit 1;

  if v_chat_id is null then
    -- Adopt an existing two-person conversation rather than creating a
    -- duplicate. Group conversations with more than two members are ignored.
    select c.id
      into v_chat_id
    from public.chats c
    where exists (
      select 1 from public.chat_members m
      where m.chat_id = c.id and m.user_id = v_user_id
    )
      and exists (
      select 1 from public.chat_members m
      where m.chat_id = c.id and m.user_id = p_other_user_id
    )
      and (
        select count(*) from public.chat_members m
        where m.chat_id = c.id
      ) = 2
    order by c.created_at asc, c.id asc
    limit 1;

    if v_chat_id is null then
      insert into public.chats (created_by)
      values (v_user_id)
      returning id into v_chat_id;

      insert into public.chat_members (chat_id, user_id)
      values
        (v_chat_id, v_user_id),
        (v_chat_id, p_other_user_id);
    end if;

    update public.chats
       set direct_key = v_key
     where id = v_chat_id
       and direct_key is null;
  end if;

  return v_chat_id;
end;
$$;

revoke all on function private.open_direct_chat(uuid) from public;
revoke all on function private.open_direct_chat(uuid) from anon;
grant usage on schema private to authenticated;
grant execute on function private.open_direct_chat(uuid) to authenticated;
