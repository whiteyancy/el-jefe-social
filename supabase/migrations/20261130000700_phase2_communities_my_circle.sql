-- EL JEFE Phase 2: public communities and private My Circle lists
create table if not exists public.communities (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 3 and 60),
  slug text not null unique,
  description text,
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.community_members (
  community_id uuid not null references public.communities(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','member')),
  joined_at timestamptz not null default now(),
  primary key (community_id,user_id)
);

alter table public.posts
  add column if not exists community_id uuid references public.communities(id) on delete set null;
create index if not exists posts_community_created_idx
  on public.posts(community_id,created_at desc);
create index if not exists community_members_user_idx
  on public.community_members(user_id,joined_at desc);

create table if not exists public.jefe_circle_members (
  owner_id uuid not null references auth.users(id) on delete cascade,
  member_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (owner_id,member_id),
  constraint jefe_circle_no_self check (owner_id <> member_id)
);

alter table public.communities enable row level security;
alter table public.community_members enable row level security;
alter table public.jefe_circle_members enable row level security;

revoke all on public.communities from anon;
revoke all on public.community_members from anon;
revoke all on public.jefe_circle_members from anon;
grant select,insert,update,delete on public.communities to authenticated;
grant select,insert,delete on public.community_members to authenticated;
grant select,insert,delete on public.jefe_circle_members to authenticated;

drop policy if exists "jefe_communities_read" on public.communities;
create policy "jefe_communities_read" on public.communities
for select to authenticated using (true);

drop policy if exists "jefe_communities_create" on public.communities;
create policy "jefe_communities_create" on public.communities
for insert to authenticated with check (created_by = (select auth.uid()));

drop policy if exists "jefe_communities_update" on public.communities;
create policy "jefe_communities_update" on public.communities
for update to authenticated using (created_by = (select auth.uid()))
with check (created_by = (select auth.uid()));

drop policy if exists "jefe_communities_delete" on public.communities;
create policy "jefe_communities_delete" on public.communities
for delete to authenticated using (created_by = (select auth.uid()));

drop policy if exists "jefe_community_members_read" on public.community_members;
create policy "jefe_community_members_read" on public.community_members
for select to authenticated using (true);

drop policy if exists "jefe_community_members_join" on public.community_members;
create policy "jefe_community_members_join" on public.community_members
for insert to authenticated with check (
  user_id = (select auth.uid())
  and (
    role = 'member'
    or (role = 'owner' and exists (
      select 1 from public.communities c
      where c.id = community_id and c.created_by = (select auth.uid())
    ))
  )
);

drop policy if exists "jefe_community_members_leave" on public.community_members;
create policy "jefe_community_members_leave" on public.community_members
for delete to authenticated using (
  user_id = (select auth.uid())
  or exists (
    select 1 from public.communities c
    where c.id = community_id and c.created_by = (select auth.uid())
  )
);

drop policy if exists "jefe_circle_read_own" on public.jefe_circle_members;
create policy "jefe_circle_read_own" on public.jefe_circle_members
for select to authenticated using (owner_id = (select auth.uid()));

drop policy if exists "jefe_circle_add_own" on public.jefe_circle_members;
create policy "jefe_circle_add_own" on public.jefe_circle_members
for insert to authenticated with check (
  owner_id = (select auth.uid()) and member_id <> (select auth.uid())
);

drop policy if exists "jefe_circle_remove_own" on public.jefe_circle_members;
create policy "jefe_circle_remove_own" on public.jefe_circle_members
for delete to authenticated using (owner_id = (select auth.uid()));
