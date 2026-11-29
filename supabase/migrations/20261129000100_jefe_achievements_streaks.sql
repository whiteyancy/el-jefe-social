-- EL JEFE achievements and daily streak foundation
create table if not exists public.jefe_daily_activity (
  user_id uuid primary key references auth.users(id) on delete cascade,
  last_active_date date not null default current_date,
  current_streak integer not null default 1 check (current_streak >= 0),
  longest_streak integer not null default 1 check (longest_streak >= 0),
  updated_at timestamptz not null default now()
);
alter table public.jefe_daily_activity enable row level security;
drop policy if exists "Users can read own JEFE activity" on public.jefe_daily_activity;
create policy "Users can read own JEFE activity" on public.jefe_daily_activity
 for select to authenticated using (auth.uid() = user_id);

create or replace function public.record_jefe_daily_activity()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  rec public.jefe_daily_activity%rowtype;
begin
  if uid is null then raise exception 'Authentication required'; end if;
  insert into public.jefe_daily_activity(user_id,last_active_date,current_streak,longest_streak)
  values(uid,current_date,1,1)
  on conflict(user_id) do nothing;

  select * into rec from public.jefe_daily_activity where user_id=uid for update;
  if rec.last_active_date < current_date then
    if rec.last_active_date = current_date - 1 then
      rec.current_streak := rec.current_streak + 1;
    else
      rec.current_streak := 1;
    end if;
    rec.longest_streak := greatest(rec.longest_streak,rec.current_streak);
    rec.last_active_date := current_date;
    rec.updated_at := now();
    update public.jefe_daily_activity
      set last_active_date=rec.last_active_date,
          current_streak=rec.current_streak,
          longest_streak=rec.longest_streak,
          updated_at=rec.updated_at
      where user_id=uid;
  end if;
  return jsonb_build_object(
    'current_streak',rec.current_streak,
    'longest_streak',rec.longest_streak,
    'activity_today',rec.last_active_date=current_date
  );
end;
$$;
revoke all on function public.record_jefe_daily_activity() from public;
grant execute on function public.record_jefe_daily_activity() to authenticated;
