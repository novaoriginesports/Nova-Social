-- NOVA DM presence and typing indicators
create table if not exists public.chat_presence (
 user_id uuid primary key references public.profiles(id) on delete cascade,
 is_online boolean not null default false,
 last_seen timestamptz not null default now()
);
alter table public.chat_presence enable row level security;
grant select, insert, update on public.chat_presence to authenticated;
create policy "Chat members view presence" on public.chat_presence for select to authenticated
using (user_id = (select auth.uid()) or exists (
 select 1 from public.chat_members mine join public.chat_members theirs on theirs.chat_id=mine.chat_id
 where mine.user_id=(select auth.uid()) and theirs.user_id=chat_presence.user_id
));
create policy "Users manage own presence" on public.chat_presence for insert to authenticated with check(user_id=(select auth.uid()));
create policy "Users update own presence" on public.chat_presence for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));

create table if not exists public.chat_typing (
 chat_id uuid not null references public.chats(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 is_typing boolean not null default false,
 updated_at timestamptz not null default now(),
 primary key(chat_id,user_id)
);
alter table public.chat_typing enable row level security;
grant select,insert,update on public.chat_typing to authenticated;
create policy "Chat members view typing" on public.chat_typing for select to authenticated using(public.is_chat_member(chat_id,(select auth.uid())));
create policy "Users set own typing" on public.chat_typing for insert to authenticated with check(user_id=(select auth.uid()) and public.is_chat_member(chat_id,(select auth.uid())));
create policy "Users update own typing" on public.chat_typing for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()) and public.is_chat_member(chat_id,(select auth.uid())));
do $$ begin
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='chat_presence') then alter publication supabase_realtime add table public.chat_presence; end if;
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='chat_typing') then alter publication supabase_realtime add table public.chat_typing; end if;
end $$;