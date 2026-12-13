-- NOVA Stories: 24-hour media stories and per-viewer seen tracking.
create table if not exists public.stories (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 media_path text not null,
 media_type text not null check (media_type in ('image','video')),
 caption text not null default '',
 created_at timestamptz not null default now(),
 expires_at timestamptz not null default (now() + interval '24 hours'),
 constraint story_expiry_window check (expires_at > created_at and expires_at <= created_at + interval '24 hours 5 minutes')
);
create index if not exists stories_user_expiry_idx on public.stories(user_id, expires_at desc);
create index if not exists stories_expiry_idx on public.stories(expires_at);
create table if not exists public.story_views (
 story_id uuid not null references public.stories(id) on delete cascade,
 viewer_id uuid not null references public.profiles(id) on delete cascade,
 viewed_at timestamptz not null default now(),
 primary key(story_id, viewer_id)
);
create index if not exists story_views_viewer_idx on public.story_views(viewer_id, viewed_at desc);
alter table public.stories enable row level security;
alter table public.story_views enable row level security;
grant select, insert, delete on public.stories to authenticated;
grant select, insert on public.story_views to authenticated;
drop policy if exists "Signed-in users view active stories" on public.stories;
create policy "Signed-in users view active stories" on public.stories for select to authenticated using (expires_at > now());
drop policy if exists "Users create own stories" on public.stories;
create policy "Users create own stories" on public.stories for insert to authenticated with check (auth.uid() = user_id and expires_at <= created_at + interval '24 hours 5 minutes');
drop policy if exists "Users delete own stories" on public.stories;
create policy "Users delete own stories" on public.stories for delete to authenticated using (auth.uid() = user_id);
drop policy if exists "Viewers read story views" on public.story_views;
create policy "Viewers read story views" on public.story_views for select to authenticated using (viewer_id = auth.uid() or exists (select 1 from public.stories s where s.id = story_id and s.user_id = auth.uid()));
drop policy if exists "Users mark stories seen" on public.story_views;
create policy "Users mark stories seen" on public.story_views for insert to authenticated with check (viewer_id = auth.uid());
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('nova-stories','nova-stories',false,104857600,array['image/jpeg','image/png','image/webp','video/mp4'])
on conflict(id) do update set public=false, file_size_limit=104857600, allowed_mime_types=array['image/jpeg','image/png','image/webp','video/mp4'];
drop policy if exists "Story media visible to signed-in users" on storage.objects;
create policy "Story media visible to signed-in users" on storage.objects for select to authenticated using (bucket_id='nova-stories');
drop policy if exists "Users upload own story media" on storage.objects;
create policy "Users upload own story media" on storage.objects for insert to authenticated with check (bucket_id='nova-stories' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "Users delete own story media" on storage.objects;
create policy "Users delete own story media" on storage.objects for delete to authenticated using (bucket_id='nova-stories' and (storage.foldername(name))[1]=auth.uid()::text);
