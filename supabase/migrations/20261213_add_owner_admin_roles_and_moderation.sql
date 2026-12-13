-- Owner & Admin role hierarchy, profile verification badges, post pinning, and moderation RLS

-- 1. Role & verification columns on public.profiles
alter table public.profiles
  add column if not exists role text not null default 'member'
    check (role in ('owner', 'admin', 'member')),
  add column if not exists is_verified boolean not null default false;

-- 2. Pinning support on public.posts
alter table public.posts
  add column if not exists is_pinned boolean not null default false;

create index if not exists posts_pinned_created_at_desc_idx
  on public.posts (is_pinned desc, created_at desc);

-- 3. Promote @a8ityakumar as the initial Owner + verified
update public.profiles
set role = 'owner',
    is_verified = true
where lower(username) = 'a8ityakumar'
   or id = 'b07d1a09-aaf0-446b-b06c-56454b6812f6';

-- 4. Staff helper (owner or admin)
create or replace function public.is_staff(uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = uid
      and role in ('owner', 'admin')
  );
$$;

-- 5. Protect profiles.role and profiles.is_verified against self-elevation
create or replace function public.protect_profile_role_and_verification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid;
  caller_role text;
  db_role text;
begin
  db_role := coalesce(current_setting('role', true), '');
  if db_role in ('postgres', 'supabase_admin', 'service_role') then
    return new;
  end if;

  caller_id := auth.uid();
  if caller_id is null then
    new.role := 'member';
    new.is_verified := false;
    return new;
  end if;

  select p.role into caller_role
  from public.profiles p
  where p.id = caller_id;

  if tg_op = 'INSERT' then
    if caller_role is distinct from 'owner' then
      new.role := 'member';
      new.is_verified := false;
    end if;
    return new;
  end if;

  if (new.role is distinct from old.role) or (new.is_verified is distinct from old.is_verified) then
    if caller_role is distinct from 'owner' then
      raise exception 'Only an owner can modify roles or verification status';
    end if;
    if old.role = 'owner' and new.role is distinct from 'owner' then
      raise exception 'Owner role cannot be removed from within the app';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists protect_profile_role_and_verification_trigger on public.profiles;
create trigger protect_profile_role_and_verification_trigger
  before insert or update on public.profiles
  for each row execute function public.protect_profile_role_and_verification();

-- 6. Protect posts.is_pinned so only owners/admins can pin posts
create or replace function public.protect_post_pin()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  db_role text;
begin
  db_role := coalesce(current_setting('role', true), '');
  if db_role in ('postgres', 'supabase_admin', 'service_role') then
    return new;
  end if;

  if tg_op = 'INSERT' then
    if coalesce(new.is_pinned, false) and not public.is_staff(auth.uid()) then
      new.is_pinned := false;
    end if;
    return new;
  end if;

  if new.is_pinned is distinct from old.is_pinned then
    if not public.is_staff(auth.uid()) then
      raise exception 'Only owners and admins can pin posts';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists protect_post_pin_trigger on public.posts;
create trigger protect_post_pin_trigger
  before insert or update on public.posts
  for each row execute function public.protect_post_pin();

-- 7. RLS policies for Owner role management + Owner/Admin moderation
drop policy if exists "Owners can update member roles and verification" on public.profiles;
create policy "Owners can update member roles and verification"
  on public.profiles for update
  to authenticated
  using (
    exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.role = 'owner'
    )
  )
  with check (
    exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.role = 'owner'
    )
  );

drop policy if exists "Staff can update posts for pinning" on public.posts;
create policy "Staff can update posts for pinning"
  on public.posts for update
  to authenticated
  using (public.is_staff((select auth.uid())))
  with check (public.is_staff((select auth.uid())));

drop policy if exists "Staff can delete any post" on public.posts;
create policy "Staff can delete any post"
  on public.posts for delete
  to authenticated
  using (public.is_staff((select auth.uid())));

drop policy if exists "Staff can delete any comment" on public.comments;
create policy "Staff can delete any comment"
  on public.comments for delete
  to authenticated
  using (public.is_staff((select auth.uid())));

drop policy if exists "Staff can delete any upload object" on storage.objects;
create policy "Staff can delete any upload object"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'uploads'
    and public.is_staff((select auth.uid()))
  );

-- 8. Explicit Owner-only RPC for clean role/verification management
create or replace function public.owner_set_profile_access(
  target_user_id uuid,
  new_role text,
  new_verified boolean
)
returns public.profiles
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_role text;
  updated_row public.profiles;
begin
  if new_role not in ('admin', 'member') then
    raise exception 'Role must be admin or member';
  end if;

  select role into caller_role
  from public.profiles
  where id = auth.uid();

  if caller_role is distinct from 'owner' then
    raise exception 'Only the owner can update roles and verification';
  end if;

  update public.profiles
  set role = case when role = 'owner' then 'owner' else new_role end,
      is_verified = new_verified,
      updated_at = now()
  where id = target_user_id
  returning * into updated_row;

  if updated_row.id is null then
    raise exception 'Target profile not found';
  end if;

  return updated_row;
end;
$$;

grant execute on function public.owner_set_profile_access(uuid, text, boolean) to authenticated;
