-- Permanent username uniqueness ledger (once used, never reusable by another account)

create table if not exists public.used_usernames (
  username_lower text primary key,
  claimed_by uuid not null,
  claimed_at timestamptz not null default now()
);

alter table public.used_usernames enable row level security;

update public.profiles
set username = lower(trim(username))
where username is not null
  and username is distinct from lower(trim(username));

insert into public.used_usernames (username_lower, claimed_by)
select lower(trim(username)), id
from public.profiles
where username is not null
  and char_length(trim(username)) >= 3
on conflict (username_lower) do nothing;

create unique index if not exists profiles_username_lower_uidx
  on public.profiles (lower(username))
  where username is not null;

create or replace function public.enforce_permanent_unique_username()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  normalized text;
  existing_owner uuid;
begin
  if new.username is null then
    return new;
  end if;

  normalized := lower(trim(regexp_replace(new.username, '^@+', '')));
  if normalized = '' then
    new.username := null;
    return new;
  end if;

  if normalized !~ '^[a-z0-9._]{3,30}$' then
    raise exception 'Username must be 3-30 characters (letters, numbers, dots, or underscores only).'
      using errcode = '22023';
  end if;

  new.username := normalized;

  select claimed_by into existing_owner
  from public.used_usernames
  where username_lower = normalized;

  if existing_owner is not null and existing_owner <> new.id then
    raise exception 'Username @% has already been used and cannot be created again.', normalized
      using errcode = '23505';
  end if;

  insert into public.used_usernames (username_lower, claimed_by)
  values (normalized, new.id)
  on conflict (username_lower) do nothing;

  return new;
end;
$$;

do $$
begin
  if not exists (
    select 1 from pg_trigger
    where tgname = 'enforce_permanent_unique_username_trigger'
  ) then
    create trigger enforce_permanent_unique_username_trigger
      before insert or update on public.profiles
      for each row execute function public.enforce_permanent_unique_username();
  end if;
end $$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  fallback_name text;
  signup_username text;
begin
  fallback_name := coalesce(
    nullif(trim(new.raw_user_meta_data->>'full_name'), ''),
    nullif(trim(new.raw_user_meta_data->>'name'), ''),
    split_part(coalesce(new.email, 'member'), '@', 1)
  );
  signup_username := lower(
    nullif(trim(regexp_replace(coalesce(new.raw_user_meta_data->>'username', ''), '^@+', '')), '')
  );

  insert into public.profiles (id, username, display_name, campus_tag, avatar_url)
  values (
    new.id,
    signup_username,
    fallback_name,
    coalesce(nullif(trim(new.raw_user_meta_data->>'campus_tag'), ''), ''),
    nullif(trim(new.raw_user_meta_data->>'avatar_url'), '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create or replace function public.is_username_available(
  candidate text,
  viewer_id uuid default null
)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  normalized text;
  effective_viewer uuid;
begin
  normalized := lower(trim(regexp_replace(coalesce(candidate, ''), '^@+', '')));
  if normalized !~ '^[a-z0-9._]{3,30}$' then
    return false;
  end if;

  effective_viewer := coalesce(viewer_id, auth.uid(), '00000000-0000-0000-0000-000000000000'::uuid);

  if exists (
    select 1 from public.used_usernames
    where username_lower = normalized
      and claimed_by <> effective_viewer
  ) then
    return false;
  end if;

  if exists (
    select 1 from public.profiles
    where lower(username) = normalized
      and id <> effective_viewer
  ) then
    return false;
  end if;

  return true;
end;
$$;

grant execute on function public.is_username_available(text, uuid) to anon, authenticated;
