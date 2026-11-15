-- Kiroween schema. Every table has RLS. Clients (role `authenticated`,
-- which includes anonymous sign-ins) can only touch their own rows.
-- No policy is granted to `anon`, so unauthenticated requests are denied.

create table if not exists public.progress (
  user_id uuid primary key default auth.uid() references auth.users on delete cascade,
  completed_levels int[] not null default '{}',
  stage int not null default 0 check (stage between 0 and 7),
  updated_at timestamptz not null default now(),
  constraint completed_levels_range check (completed_levels <@ array[1,2,3,4,5,6,7])
);

-- Log of rule edits made by the player (the "rule table" history).
create table if not exists public.ai_rules (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  level int not null check (level between 1 and 7),
  edit jsonb not null check (pg_column_size(edit) < 1024),
  created_at timestamptz not null default now()
);

-- WARD's lines as shown to the player.
create table if not exists public.ai_turns (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  level int not null check (level between 1 and 7),
  line text not null check (char_length(line) <= 280),
  is_fallback boolean not null,
  created_at timestamptz not null default now()
);

-- Rate-limit ledger for warden-chat. Service role only.
create table if not exists public.warden_rate (
  id bigint generated always as identity primary key,
  user_id uuid not null,
  ts timestamptz not null default now()
);
create index if not exists warden_rate_user_ts on public.warden_rate (user_id, ts);
create index if not exists ai_rules_user on public.ai_rules (user_id);
create index if not exists ai_turns_user on public.ai_turns (user_id);

alter table public.progress enable row level security;
alter table public.ai_rules enable row level security;
alter table public.ai_turns enable row level security;
alter table public.warden_rate enable row level security; -- no policies: no client access

revoke all on public.warden_rate from anon, authenticated;
revoke all on public.progress, public.ai_rules, public.ai_turns from anon;

-- progress: select / insert / update own row
drop policy if exists progress_select_own on public.progress;
create policy progress_select_own on public.progress
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists progress_insert_own on public.progress;
create policy progress_insert_own on public.progress
  for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists progress_update_own on public.progress;
create policy progress_update_own on public.progress
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- ai_rules: select / insert own rows
drop policy if exists ai_rules_select_own on public.ai_rules;
create policy ai_rules_select_own on public.ai_rules
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists ai_rules_insert_own on public.ai_rules;
create policy ai_rules_insert_own on public.ai_rules
  for insert to authenticated with check (user_id = (select auth.uid()));

-- ai_turns: select / insert own rows
drop policy if exists ai_turns_select_own on public.ai_turns;
create policy ai_turns_select_own on public.ai_turns
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists ai_turns_insert_own on public.ai_turns;
create policy ai_turns_insert_own on public.ai_turns
  for insert to authenticated with check (user_id = (select auth.uid()));

-- Housekeeping: rate rows older than a day are useless.
create or replace function public.prune_warden_rate() returns void
language sql security definer set search_path = public as $$
  delete from public.warden_rate where ts < now() - interval '1 day';
$$;
revoke all on function public.prune_warden_rate() from public, anon, authenticated;
