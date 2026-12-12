alter policy "Follows are viewable by everyone"
  on public.follows
  to authenticated
  using (
    (select auth.uid()) = follower_id
    or (select auth.uid()) = following_id
  );

create or replace function public.get_follow_counts(target_user_id uuid)
returns table(follower_count bigint, following_count bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select count(*) from public.follows where following_id = target_user_id) as follower_count,
    (select count(*) from public.follows where follower_id = target_user_id) as following_count;
$$;

grant execute on function public.get_follow_counts(uuid) to anon, authenticated;
