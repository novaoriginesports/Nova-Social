-- NOVA SOCIAL: direct-message read receipts
create table if not exists public.message_reads (
  message_id uuid not null references public.messages(id) on delete cascade,
  chat_id uuid not null references public.chats(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (message_id, user_id)
);
create index if not exists message_reads_chat_idx on public.message_reads(chat_id, read_at desc);
alter table public.message_reads enable row level security;
grant select, insert on public.message_reads to authenticated;

drop policy if exists "Chat members read message receipts" on public.message_reads;
create policy "Chat members read message receipts" on public.message_reads
for select to authenticated
using (public.is_chat_member(message_reads.chat_id, (select auth.uid())));

drop policy if exists "Recipients mark messages read" on public.message_reads;
create policy "Recipients mark messages read" on public.message_reads
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and public.is_chat_member(chat_id, (select auth.uid()))
  and exists (
    select 1 from public.messages m
    where m.id = message_reads.message_id and m.chat_id = message_reads.chat_id and m.sender_id <> (select auth.uid())
  )
);

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'message_reads'
  ) then
    alter publication supabase_realtime add table public.message_reads;
  end if;
end
$$;
