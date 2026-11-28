-- NEBULA backend — initial schema, row-level security and policies.
-- Target: Supabase Postgres 15+ (also exercised against PGlite in tests).
-- All browser-facing tables live in public and are protected by RLS.

-- Supabase provides anon/authenticated; create them when running on vanilla Postgres.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
end $$;

grant usage on schema public to anon, authenticated;

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  handle text not null unique check (handle ~ '^[a-z0-9_]{3,24}$'),
  locale text not null default 'ru' check (locale in ('ru', 'en')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.community_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid references auth.users (id) on delete set null,
  author_name text not null check (char_length(author_name) between 2 and 40),
  chapter text not null check (chapter in ('chapter-1', 'chapter-2', 'chapter-3', 'general')),
  title text not null check (char_length(title) between 4 and 120),
  body text not null check (char_length(body) between 20 and 4000),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.community_reports (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.community_posts (id) on delete cascade,
  reporter_id uuid not null references auth.users (id) on delete cascade,
  reason text not null check (reason in ('spoiler', 'abuse', 'spam', 'other')),
  note text check (note is null or char_length(note) <= 500),
  created_at timestamptz not null default now(),
  unique (post_id, reporter_id)
);

create table if not exists public.playtest_feedback (
  id uuid primary key default gen_random_uuid(),
  build text not null check (build ~ '^[0-9]+\.[0-9]+\.[0-9]+(-[a-z0-9.]+)?$'),
  chapter text not null check (chapter in ('chapter-1', 'chapter-2', 'chapter-3', 'full')),
  rating smallint not null check (rating between 1 and 5),
  message text not null check (char_length(message) between 10 and 2000),
  contact text check (contact is null or char_length(contact) <= 120),
  locale text not null default 'ru' check (locale in ('ru', 'en')),
  status text not null default 'new' check (status in ('new', 'triaged', 'closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.newsletter_signups (
  id uuid primary key default gen_random_uuid(),
  email text not null unique check (email = lower(email) and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' and char_length(email) <= 254),
  locale text not null default 'ru' check (locale in ('ru', 'en')),
  consent boolean not null check (consent),
  confirmed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.save_snapshots (
  user_id uuid not null references auth.users (id) on delete cascade,
  slot smallint not null check (slot between 1 and 9),
  payload jsonb not null check (jsonb_typeof(payload) = 'object' and pg_column_size(payload) <= 65536),
  checksum text not null check (checksum ~ '^[a-f0-9]{64}$'),
  updated_at timestamptz not null default now(),
  primary key (user_id, slot)
);

create index if not exists community_posts_feed_idx
  on public.community_posts (status, created_at desc);
create index if not exists community_posts_author_idx
  on public.community_posts (author_id, created_at desc);
create index if not exists community_reports_post_idx
  on public.community_reports (post_id);
create index if not exists playtest_feedback_created_idx
  on public.playtest_feedback (created_at desc);

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_touch_updated_at on public.profiles;
create trigger profiles_touch_updated_at
  before update on public.profiles
  for each row execute function public.touch_updated_at();

drop trigger if exists community_posts_touch_updated_at on public.community_posts;
create trigger community_posts_touch_updated_at
  before update on public.community_posts
  for each row execute function public.touch_updated_at();

alter table public.profiles enable row level security;
alter table public.community_posts enable row level security;
alter table public.community_reports enable row level security;
alter table public.playtest_feedback enable row level security;
alter table public.newsletter_signups enable row level security;
alter table public.save_snapshots enable row level security;

revoke all on public.profiles from anon, authenticated;
revoke all on public.community_posts from anon, authenticated;
revoke all on public.community_reports from anon, authenticated;
revoke all on public.playtest_feedback from anon, authenticated;
revoke all on public.newsletter_signups from anon, authenticated;
revoke all on public.save_snapshots from anon, authenticated;

grant select on public.profiles to anon, authenticated;
grant insert, update on public.profiles to authenticated;

grant select on public.community_posts to anon, authenticated;
grant insert, update, delete on public.community_posts to authenticated;

grant insert, select on public.community_reports to authenticated;
grant insert on public.playtest_feedback to anon, authenticated;
grant insert on public.newsletter_signups to anon, authenticated;
grant select, insert, update, delete on public.save_snapshots to authenticated;

-- Profiles: public handles are readable; only the owner writes their row.
drop policy if exists profiles_public_read on public.profiles;
create policy profiles_public_read
  on public.profiles for select
  to anon, authenticated
  using (true);

drop policy if exists profiles_own_insert on public.profiles;
create policy profiles_own_insert
  on public.profiles for insert
  to authenticated
  with check (id = auth.uid());

drop policy if exists profiles_own_update on public.profiles;
create policy profiles_own_update
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Community posts: approved posts are public; authors see and edit their pending post.
drop policy if exists community_posts_read on public.community_posts;
create policy community_posts_read
  on public.community_posts for select
  to anon, authenticated
  using (status = 'approved' or author_id = auth.uid());

drop policy if exists community_posts_insert on public.community_posts;
create policy community_posts_insert
  on public.community_posts for insert
  to authenticated
  with check (author_id = auth.uid() and status = 'pending');

drop policy if exists community_posts_update on public.community_posts;
create policy community_posts_update
  on public.community_posts for update
  to authenticated
  using (author_id = auth.uid() and status = 'pending')
  with check (author_id = auth.uid() and status = 'pending');

drop policy if exists community_posts_delete on public.community_posts;
create policy community_posts_delete
  on public.community_posts for delete
  to authenticated
  using (author_id = auth.uid() and status = 'pending');

-- Reports: a signed-in reader may report once and read their own report.
drop policy if exists community_reports_insert on public.community_reports;
create policy community_reports_insert
  on public.community_reports for insert
  to authenticated
  with check (reporter_id = auth.uid());

drop policy if exists community_reports_own_read on public.community_reports;
create policy community_reports_own_read
  on public.community_reports for select
  to authenticated
  using (reporter_id = auth.uid());

-- Feedback and newsletter are write-only for the public.
drop policy if exists playtest_feedback_insert on public.playtest_feedback;
create policy playtest_feedback_insert
  on public.playtest_feedback for insert
  to anon, authenticated
  with check (true);

drop policy if exists newsletter_signups_insert on public.newsletter_signups;
create policy newsletter_signups_insert
  on public.newsletter_signups for insert
  to anon, authenticated
  with check (consent = true);

-- Cloud saves are strictly per-user.
drop policy if exists save_snapshots_own on public.save_snapshots;
create policy save_snapshots_own
  on public.save_snapshots for all
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

comment on table public.community_posts is
  'Community stories. New rows start pending; approval is performed by a service-role worker, never by the client.';
comment on table public.save_snapshots is
  'Optional cloud mirror of local saves. Payload is capped at 64 KiB and checksummed by the client.';