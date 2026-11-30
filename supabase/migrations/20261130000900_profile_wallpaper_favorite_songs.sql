-- EL JEFE: MySpace-style profile wallpaper and favorite songs
alter table public.profiles
  add column if not exists profile_wallpaper_url text,
  add column if not exists favorite_songs jsonb not null default '[]'::jsonb;

-- Favorite songs are stored as a JSON array and the profile UI limits each member to five.
