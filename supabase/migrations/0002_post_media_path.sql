-- Keep the repository schema aligned with the active LUMIO Supabase project.
-- Storage object paths are stored in media_path; media_url remains for compatibility.
alter table public.posts
  add column if not exists media_path text;

update public.posts
set media_path = media_url
where media_path is null
  and media_url is not null;
