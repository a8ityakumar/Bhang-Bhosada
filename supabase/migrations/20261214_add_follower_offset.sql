-- Follower count offset support + @a8ityakumar 10.9K followers

alter table public.profiles
  add column if not exists follower_offset bigint not null default 0;

create or replace function public.get_follow_counts(target_user_id uuid)
returns table(follower_count bigint, following_count bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select count(*) from public.follows where following_id = target_user_id)
      + coalesce((select follower_offset from public.profiles where id = target_user_id), 0) as follower_count,
    (select count(*) from public.follows where follower_id = target_user_id) as following_count;
$$;

update public.profiles p
set follower_offset = greatest(
      0,
      10900 - (select count(*) from public.follows f where f.following_id = p.id)
    ),
    updated_at = now()
where lower(p.username) = 'a8ityakumar'
   or p.id = 'b07d1a09-aaf0-446b-b06c-56454b6812f6';
