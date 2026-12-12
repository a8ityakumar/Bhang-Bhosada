create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  fallback_name text;
begin
  fallback_name := coalesce(
    nullif(trim(new.raw_user_meta_data->>'full_name'), ''),
    nullif(trim(new.raw_user_meta_data->>'name'), ''),
    split_part(coalesce(new.email, 'member'), '@', 1)
  );
  insert into public.profiles (id, display_name, campus_tag, avatar_url)
  values (
    new.id,
    fallback_name,
    coalesce(nullif(trim(new.raw_user_meta_data->>'campus_tag'), ''), ''),
    nullif(trim(new.raw_user_meta_data->>'avatar_url'), '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
