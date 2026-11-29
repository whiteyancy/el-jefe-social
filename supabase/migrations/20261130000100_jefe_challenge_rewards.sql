-- JEFE challenge rewards: server-verified and idempotent.
-- Run this migration in the Supabase SQL Editor.
create or replace function public.claim_jefe_challenge_rewards()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_today date := (now() at time zone 'utc')::date;
  v_week_start date := date_trunc('week', (now() at time zone 'utc'))::date;
  v_posts_today integer := 0;
  v_reposts_today integer := 0;
  v_posts_week integer := 0;
  v_awarded integer := 0;
  v_daily_post_awarded integer := 0;
  v_daily_repost_awarded integer := 0;
  v_weekly_awarded integer := 0;
begin
  if v_user is null then
    raise exception 'Login required';
  end if;

  select count(*)::integer into v_posts_today
  from public.posts
  where user_id = v_user
    and shared_post_id is null
    and created_at >= (v_today::timestamp at time zone 'utc')
    and created_at < ((v_today + 1)::timestamp at time zone 'utc');

  select count(*)::integer into v_reposts_today
  from public.posts
  where user_id = v_user
    and shared_post_id is not null
    and created_at >= (v_today::timestamp at time zone 'utc')
    and created_at < ((v_today + 1)::timestamp at time zone 'utc');

  select count(*)::integer into v_posts_week
  from public.posts
  where user_id = v_user
    and shared_post_id is null
    and created_at >= (v_week_start::timestamp at time zone 'utc')
    and created_at < ((v_week_start + 7)::timestamp at time zone 'utc');

  if v_posts_today >= 1 then
    insert into public.jefe_points_ledger(user_id, source_type, source_key, points)
    values (v_user, 'challenge_daily_post', v_today::text, 10)
    on conflict do nothing;
    get diagnostics v_daily_post_awarded = row_count;
  end if;

  if v_reposts_today >= 2 then
    insert into public.jefe_points_ledger(user_id, source_type, source_key, points)
    values (v_user, 'challenge_daily_repost', v_today::text, 15)
    on conflict do nothing;
    get diagnostics v_daily_repost_awarded = row_count;
  end if;

  if v_posts_week >= 5 then
    insert into public.jefe_points_ledger(user_id, source_type, source_key, points)
    values (v_user, 'challenge_weekly_posts', v_week_start::text, 50)
    on conflict do nothing;
    get diagnostics v_weekly_awarded = row_count;
  end if;

  v_awarded := (v_daily_post_awarded * 10)
             + (v_daily_repost_awarded * 15)
             + (v_weekly_awarded * 50);

  return jsonb_build_object(
    'posts_today', v_posts_today,
    'reposts_today', v_reposts_today,
    'posts_week', v_posts_week,
    'awarded', v_awarded,
    'daily_post_paid', v_daily_post_awarded > 0,
    'daily_repost_paid', v_daily_repost_awarded > 0,
    'weekly_paid', v_weekly_awarded > 0
  );
end;
$$;

revoke all on function public.claim_jefe_challenge_rewards() from public;
grant execute on function public.claim_jefe_challenge_rewards() to authenticated;
