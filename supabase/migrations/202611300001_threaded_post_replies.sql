-- EL JEFE: threaded post replies
-- Run this once in the Supabase SQL Editor for the EL JEFE project.
alter table public.comments
  add column if not exists parent_comment_id uuid
  references public.comments(id) on delete cascade;

create index if not exists comments_parent_comment_id_idx
  on public.comments(parent_comment_id);
