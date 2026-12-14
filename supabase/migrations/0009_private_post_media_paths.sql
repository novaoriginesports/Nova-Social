-- Persist private Storage object paths; never store expiring signed URLs as the source of truth.
alter table public.posts add column if not exists media_path text;
create index if not exists posts_user_created_media_idx
  on public.posts(user_id, created_at desc)
  where media_path is not null;
