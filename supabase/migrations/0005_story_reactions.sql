create table if not exists public.story_reactions (
 story_id uuid not null references public.stories(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 reaction text not null check (reaction in ('❤️','🔥','😂','😍','👏')),
 created_at timestamptz not null default now(),
 primary key(story_id,user_id)
);
alter table public.story_reactions enable row level security;
grant select,insert,update,delete on public.story_reactions to authenticated;
drop policy if exists "Story owners and reactors can view reactions" on public.story_reactions;
create policy "Story owners and reactors can view reactions" on public.story_reactions for select to authenticated using (
 user_id=auth.uid() or exists(select 1 from public.stories s where s.id=story_id and s.user_id=auth.uid())
);
drop policy if exists "Users react to active stories" on public.story_reactions;
create policy "Users react to active stories" on public.story_reactions for insert to authenticated with check (
 user_id=auth.uid() and exists(select 1 from public.stories s where s.id=story_id and s.expires_at>now() and s.user_id<>auth.uid())
);
drop policy if exists "Users update own story reaction" on public.story_reactions;
create policy "Users update own story reaction" on public.story_reactions for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
drop policy if exists "Users remove own story reaction" on public.story_reactions;
create policy "Users remove own story reaction" on public.story_reactions for delete to authenticated using(user_id=auth.uid());
