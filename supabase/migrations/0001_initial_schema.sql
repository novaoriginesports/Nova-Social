-- NOVA SOCIAL AI: Supabase primary social backend
-- Apply in Supabase SQL Editor. Firebase is reserved for push notifications (FCM).

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null,
  display_name text not null default 'NOVA Creator',
  bio text not null default '',
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint username_format check (username ~ '^[A-Za-z0-9_]{3,30}$')
);

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  caption text not null default '',
  media_url text,
  media_type text not null default 'image' check (media_type in ('image','video','text')),
  created_at timestamptz not null default now()
);

create table if not exists public.follows (
  follower_id uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  constraint no_self_follow check (follower_id <> following_id)
);

create table if not exists public.post_likes (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);

create table if not exists public.chats (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  last_message_at timestamptz
);

create table if not exists public.chat_members (
  chat_id uuid not null references public.chats(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (chat_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  chat_id uuid not null references public.chats(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null default '',
  media_url text,
  message_type text not null default 'text' check (message_type in ('text','image','video')),
  created_at timestamptz not null default now()
);

create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  token text not null unique,
  platform text not null default 'android' check (platform in ('android','ios','web')),
  updated_at timestamptz not null default now()
);

create index if not exists posts_user_created_idx on public.posts(user_id, created_at desc);
create index if not exists posts_created_idx on public.posts(created_at desc);
create index if not exists follows_following_idx on public.follows(following_id);
create index if not exists comments_post_created_idx on public.comments(post_id, created_at);
create index if not exists messages_chat_created_idx on public.messages(chat_id, created_at);
create index if not exists device_tokens_user_idx on public.device_tokens(user_id);

alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.follows enable row level security;
alter table public.post_likes enable row level security;
alter table public.comments enable row level security;
alter table public.chats enable row level security;
alter table public.chat_members enable row level security;
alter table public.messages enable row level security;
alter table public.device_tokens enable row level security;

-- SECURITY DEFINER prevents recursive RLS evaluation when checking membership.
create or replace function public.is_chat_member(p_chat_id uuid, p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $
  select p_user_id = auth.uid() and exists (
    select 1
    from public.chat_members m
    where m.chat_id = p_chat_id and m.user_id = p_user_id
  );
$;

revoke all on function public.is_chat_member(uuid, uuid) from public;
grant execute on function public.is_chat_member(uuid, uuid) to authenticated;

alter table public.device_tokens enable row level security;


create policy "Profiles visible to signed-in users" on public.profiles
for select to authenticated using (true);
create policy "Users create own profile" on public.profiles
for insert to authenticated with check (auth.uid() = id);
create policy "Users update own profile" on public.profiles
for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

create policy "Signed-in users read posts" on public.posts
for select to authenticated using (true);
create policy "Users create own posts" on public.posts
for insert to authenticated with check (auth.uid() = user_id);
create policy "Authors update own posts" on public.posts
for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "Authors delete own posts" on public.posts
for delete to authenticated using (auth.uid() = user_id);

create policy "Follows visible to signed-in users" on public.follows
for select to authenticated using (true);
create policy "Users follow as themselves" on public.follows
for insert to authenticated with check (auth.uid() = follower_id);
create policy "Users unfollow as themselves" on public.follows
for delete to authenticated using (auth.uid() = follower_id);

create policy "Likes visible to signed-in users" on public.post_likes
for select to authenticated using (true);
create policy "Users like as themselves" on public.post_likes
for insert to authenticated with check (auth.uid() = user_id);
create policy "Users remove own likes" on public.post_likes
for delete to authenticated using (auth.uid() = user_id);

create policy "Comments visible to signed-in users" on public.comments
for select to authenticated using (true);
create policy "Users comment as themselves" on public.comments
for insert to authenticated with check (auth.uid() = user_id);
create policy "Users edit own comments" on public.comments
for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "Users delete own comments" on public.comments
for delete to authenticated using (auth.uid() = user_id);

create policy "Users read own device tokens" on public.device_tokens for select to authenticated using ((select auth.uid()) = user_id);
create policy "Users register own device tokens" on public.device_tokens for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Users update own device tokens" on public.device_tokens for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Users remove own device tokens" on public.device_tokens for delete to authenticated using ((select auth.uid()) = user_id);

create policy "Members read their chats" on public.chats
for select to authenticated using (public.is_chat_member(id, auth.uid()));
create policy "Users create chats they own" on public.chats
for insert to authenticated with check (created_by = auth.uid());
create policy "Members read membership" on public.chat_members
for select to authenticated using (public.is_chat_member(chat_id, auth.uid()));
create policy "Chat creator adds members" on public.chat_members
for insert to authenticated with check (
  exists (
    select 1 from public.chats c
    where c.id = chat_members.chat_id and c.created_by = (select auth.uid())
  )
);
create policy "Members read chat messages" on public.messages
for select to authenticated using (
  public.is_chat_member(messages.chat_id, auth.uid())
);
create policy "Members send as themselves" on public.messages
for insert to authenticated with check (
  auth.uid() = sender_id and
  exists (select 1 from public.chat_members m where m.chat_id = messages.chat_id and m.user_id = auth.uid())
);

-- Storage buckets: run once; private media is served using signed URLs.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('nova-avatars', 'nova-avatars', true, 5242880, array['image/jpeg','image/png','image/webp']),
  ('nova-posts', 'nova-posts', false, 104857600, array['image/jpeg','image/png','image/webp','video/mp4'])
on conflict (id) do nothing;

create policy "Avatar images readable" on storage.objects
for select to authenticated using (bucket_id = 'nova-avatars');
create policy "Users upload own avatar" on storage.objects
for insert to authenticated with check (
  bucket_id = 'nova-avatars' and (storage.foldername(name))[1] = auth.uid()::text
);
create policy "Users update own avatar" on storage.objects
for update to authenticated using (
  bucket_id = 'nova-avatars' and (storage.foldername(name))[1] = auth.uid()::text
);
create policy "Users delete own avatar" on storage.objects
for delete to authenticated using (
  bucket_id = 'nova-avatars' and (storage.foldername(name))[1] = auth.uid()::text
);
create policy "Post media readable by signed-in users" on storage.objects
for select to authenticated using (bucket_id = 'nova-posts');
create policy "Users upload own post media" on storage.objects
for insert to authenticated with check (
  bucket_id = 'nova-posts' and (storage.foldername(name))[1] = auth.uid()::text
);
