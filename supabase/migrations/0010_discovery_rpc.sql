-- Efficient, viewer-aware creator discovery without downloading the entire follows table.
create or replace function public.nova_discover_people(p_limit integer default 50, p_offset integer default 0)
returns table (
  id uuid,
  username text,
  display_name text,
  bio text,
  avatar_url text,
  created_at timestamptz,
  follower_count bigint,
  is_following boolean
)
language sql
stable
security invoker
set search_path = public
as $$
  select
    p.id,
    p.username,
    p.display_name,
    p.bio,
    p.avatar_url,
    p.created_at,
    (select count(*) from public.follows f where f.following_id = p.id) as follower_count,
    exists (
      select 1 from public.follows mine
      where mine.follower_id = auth.uid() and mine.following_id = p.id
    ) as is_following
  from public.profiles p
  where p.id <> auth.uid()
  order by p.created_at desc, p.id
  limit greatest(1, least(coalesce(p_limit, 50), 100))
  offset greatest(coalesce(p_offset, 0), 0);
$$;

revoke all on function public.nova_discover_people(integer, integer) from public, anon;
grant execute on function public.nova_discover_people(integer, integer) to authenticated;
