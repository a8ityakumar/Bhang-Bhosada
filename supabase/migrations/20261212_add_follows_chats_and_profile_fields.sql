alter table public.profiles
  add column if not exists status_note text not null default '',
  add column if not exists website_url text not null default '';

create table if not exists public.follows (
  follower_id uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  constraint follows_no_self check (follower_id <> following_id)
);

create index if not exists follows_following_id_idx
  on public.follows (following_id);

alter table public.follows enable row level security;

grant select on public.follows to anon, authenticated;
grant insert, delete on public.follows to authenticated;

create policy "Follows are viewable by everyone"
  on public.follows for select
  to anon, authenticated
  using (true);

create policy "Authenticated users can follow others"
  on public.follows for insert
  to authenticated
  with check ((select auth.uid()) = follower_id);

create policy "Users can unfollow others"
  on public.follows for delete
  to authenticated
  using ((select auth.uid()) = follower_id);

create table if not exists public.direct_messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(btrim(body)) > 0),
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists dm_sender_recipient_created_idx
  on public.direct_messages (sender_id, recipient_id, created_at desc);

create index if not exists dm_recipient_sender_created_idx
  on public.direct_messages (recipient_id, sender_id, created_at desc);

create index if not exists dm_recipient_unread_idx
  on public.direct_messages (recipient_id)
  where (read_at is null);

alter table public.direct_messages enable row level security;

grant select, insert, update, delete on public.direct_messages to authenticated;

create policy "Participants can read their direct messages"
  on public.direct_messages for select
  to authenticated
  using ((select auth.uid()) = sender_id or (select auth.uid()) = recipient_id);

create policy "Users can send direct messages as themselves"
  on public.direct_messages for insert
  to authenticated
  with check ((select auth.uid()) = sender_id);

create policy "Recipients can mark messages read"
  on public.direct_messages for update
  to authenticated
  using ((select auth.uid()) = recipient_id)
  with check ((select auth.uid()) = recipient_id);

create policy "Senders can delete their own messages"
  on public.direct_messages for delete
  to authenticated
  using ((select auth.uid()) = sender_id);

alter publication supabase_realtime add table public.follows;
alter publication supabase_realtime add table public.direct_messages;
