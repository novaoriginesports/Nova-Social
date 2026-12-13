-- NOVA SOCIAL: real activity notifications with owner-only access.
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  actor_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('like','follow','comment')),
  post_id uuid references public.posts(id) on delete cascade,
  created_at timestamptz not null default now(),
  is_read boolean not null default false,
  constraint notifications_not_self check (recipient_id <> actor_id)
);
create index if not exists notifications_recipient_created_idx on public.notifications(recipient_id, created_at desc);
create index if not exists notifications_recipient_unread_idx on public.notifications(recipient_id, is_read, created_at desc);
alter table public.notifications enable row level security;
grant select, update on public.notifications to authenticated;
drop policy if exists "Users read their own notifications" on public.notifications;
create policy "Users read their own notifications" on public.notifications for select to authenticated using ((select auth.uid()) = recipient_id);
drop policy if exists "Users mark their own notifications read" on public.notifications;
create policy "Users mark their own notifications read" on public.notifications for update to authenticated using ((select auth.uid()) = recipient_id) with check ((select auth.uid()) = recipient_id);
create or replace function public.create_nova_activity_notification()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_recipient uuid;
  v_actor uuid;
  v_kind text;
  v_post_id uuid;
begin
  if tg_table_name = 'follows' then
    v_recipient := new.following_id;
    v_actor := new.follower_id;
    v_kind := 'follow';
    v_post_id := null;
  elsif tg_table_name = 'post_likes' then
    v_actor := new.user_id;
    select user_id into v_recipient from public.posts where id = new.post_id;
    v_kind := 'like';
    v_post_id := new.post_id;
  elsif tg_table_name = 'comments' then
    v_actor := new.user_id;
    select user_id into v_recipient from public.posts where id = new.post_id;
    v_kind := 'comment';
    v_post_id := new.post_id;
  else
    return new;
  end if;

  if v_recipient is not null and v_actor is not null and v_recipient <> v_actor then
    insert into public.notifications(recipient_id, actor_id, kind, post_id)
    values (v_recipient, v_actor, v_kind, v_post_id);
  end if;
  return new;
end;
$$;
revoke all on function public.create_nova_activity_notification() from public, anon, authenticated;

drop trigger if exists follows_activity_notification on public.follows;
create trigger follows_activity_notification after insert on public.follows for each row execute function public.create_nova_activity_notification();
drop trigger if exists post_likes_activity_notification on public.post_likes;
create trigger post_likes_activity_notification after insert on public.post_likes for each row execute function public.create_nova_activity_notification();
drop trigger if exists comments_activity_notification on public.comments;
create trigger comments_activity_notification after insert on public.comments for each row execute function public.create_nova_activity_notification();
do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='notifications') then
    alter publication supabase_realtime add table public.notifications;
  end if;
end
$$;
