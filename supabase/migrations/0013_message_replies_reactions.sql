-- NOVA SOCIAL: message replies and reactions
alter table public.messages
  add column if not exists reply_to_message_id uuid references public.messages(id) on delete set null;
create index if not exists messages_reply_to_idx
  on public.messages(reply_to_message_id) where reply_to_message_id is not null;

create table if not exists public.message_reactions (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.messages(id) on delete cascade,
  chat_id uuid not null references public.chats(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  reaction text not null check (reaction in ('❤️','😂','😮','😢','🔥','👏')),
  created_at timestamptz not null default now(),
  unique (message_id, user_id, reaction)
);
create index if not exists message_reactions_chat_idx
  on public.message_reactions(chat_id, message_id);
alter table public.message_reactions enable row level security;
grant select, insert, delete on public.message_reactions to authenticated;

drop policy if exists "Chat members read message reactions" on public.message_reactions;
create policy "Chat members read message reactions" on public.message_reactions
for select to authenticated
using (public.is_chat_member(chat_id, (select auth.uid())));

drop policy if exists "Members react to chat messages" on public.message_reactions;
create policy "Members react to chat messages" on public.message_reactions
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and public.is_chat_member(chat_id, (select auth.uid()))
  and exists (select 1 from public.messages m where m.id = message_id and m.chat_id = chat_id)
);

drop policy if exists "Users remove own message reactions" on public.message_reactions;
create policy "Users remove own message reactions" on public.message_reactions
for delete to authenticated
using (user_id = (select auth.uid()) and public.is_chat_member(chat_id, (select auth.uid())));

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'message_reactions'
  ) then
    alter publication supabase_realtime add table public.message_reactions;
  end if;
end
$$;
