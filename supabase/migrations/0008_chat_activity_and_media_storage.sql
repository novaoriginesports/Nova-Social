-- NOVA DM hardening: permit members to advance chat activity timestamps.
grant update (last_message_at) on public.chats to authenticated;

drop policy if exists "Members update chat activity" on public.chats;
create policy "Members update chat activity" on public.chats
for update to authenticated
using (public.is_chat_member(id, (select auth.uid())))
with check (public.is_chat_member(id, (select auth.uid())));
