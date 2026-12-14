-- Add optional profile header banner URL for Accounts / Profile view
alter table public.profiles
  add column if not exists banner_url text;
