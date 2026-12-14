-- Enable Supabase Realtime for social post likes and comments.
-- Safe to re-run: only add tables that are not already in the publication.
do $$
declare
  target_table text;
begin
  foreach target_table in array array['post_likes', 'comments']
  loop
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = target_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', target_table);
    end if;
  end loop;
end
$$;
