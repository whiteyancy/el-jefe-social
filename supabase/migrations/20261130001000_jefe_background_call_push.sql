create table if not exists public.jefe_push_subscriptions (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 endpoint text not null unique,
 subscription jsonb not null,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table public.jefe_push_subscriptions enable row level security;
drop policy if exists "Members manage their own push subscriptions" on public.jefe_push_subscriptions;
create policy "Members manage their own push subscriptions"
on public.jefe_push_subscriptions for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));
grant select, insert, update, delete on public.jefe_push_subscriptions to authenticated;

create table if not exists public.jefe_call_invites (
 id uuid primary key default gen_random_uuid(),
 caller_id uuid not null references auth.users(id) on delete cascade,
 recipient_id uuid not null references auth.users(id) on delete cascade,
 caller_name text not null default 'An EL JEFE member',
 mode text not null check (mode in ('audio','video')),
 offer jsonb not null,
 status text not null default 'pending' check (status in ('pending','accepted','declined','cancelled','missed')),
 created_at timestamptz not null default now(),
 expires_at timestamptz not null default (now() + interval '90 seconds')
);
create index if not exists jefe_call_invites_recipient_pending_idx
 on public.jefe_call_invites(recipient_id, created_at desc) where status='pending';
alter table public.jefe_call_invites enable row level security;
drop policy if exists "Call participants can read their invites" on public.jefe_call_invites;
create policy "Call participants can read their invites"
on public.jefe_call_invites for select to authenticated
using (caller_id = (select auth.uid()) or recipient_id = (select auth.uid()));
drop policy if exists "Recipients can update call invite status" on public.jefe_call_invites;
create policy "Recipients can update call invite status"
on public.jefe_call_invites for update to authenticated
using (recipient_id = (select auth.uid()))
with check (recipient_id = (select auth.uid()));
revoke update on public.jefe_call_invites from authenticated;
grant select, update(status) on public.jefe_call_invites to authenticated;
revoke insert, delete on public.jefe_call_invites from anon, authenticated;
