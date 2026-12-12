alter table public.profiles
  add column if not exists bio text not null default '';

create table if not exists public.post_bookmarks (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create index if not exists post_bookmarks_user_id_idx on public.post_bookmarks (user_id);

alter table public.post_bookmarks enable row level security;

grant select, insert, delete on public.post_bookmarks to authenticated;

create policy "Users can view their own bookmarks"
  on public.post_bookmarks for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Authenticated users can bookmark posts"
  on public.post_bookmarks for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can remove their own bookmarks"
  on public.post_bookmarks for delete
  to authenticated
  using ((select auth.uid()) = user_id);
