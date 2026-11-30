-- EL JEFE Shorts: unique member view counts
create table if not exists public.jefe_short_views (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

alter table public.jefe_short_views enable row level security;
revoke all on table public.jefe_short_views from anon, authenticated;

create or replace function public.record_jefe_short_view(p_post_id uuid)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_count bigint;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  if p_post_id is null or not exists (
    select 1 from public.posts
    where id = p_post_id and media_type = 'video'
  ) then
    raise exception 'Short not found';
  end if;

  insert into public.jefe_short_views (post_id, user_id)
  values (p_post_id, v_user_id)
  on conflict (post_id, user_id) do nothing;

  select count(*) into v_count
  from public.jefe_short_views
  where post_id = p_post_id;

  return v_count;
end;
$$;

create or replace function public.get_jefe_short_view_counts(p_post_ids uuid[])
returns table(post_id uuid, view_count bigint)
language sql
security definer
set search_path = ''
as $$
  select p.id, count(v.user_id)::bigint
  from unnest(coalesce(p_post_ids, array[]::uuid[])) as requested(id)
  join public.posts p on p.id = requested.id and p.media_type = 'video'
  left join public.jefe_short_views v on v.post_id = p.id
  group by p.id;
$$;

revoke all on function public.record_jefe_short_view(uuid) from public, anon;
revoke all on function public.get_jefe_short_view_counts(uuid[]) from public, anon;
grant execute on function public.record_jefe_short_view(uuid) to authenticated;
grant execute on function public.get_jefe_short_view_counts(uuid[]) to authenticated;
