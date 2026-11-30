-- EL JEFE profile customization fields
alter table public.profiles
  add column if not exists cover_photo_url text,
  add column if not exists headline text,
  add column if not exists pronouns text,
  add column if not exists location text,
  add column if not exists website text;

create index if not exists follows_following_id_idx
  on public.follows(following_id);
