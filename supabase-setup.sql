-- Run this once in Supabase: SQL Editor -> New query -> Run.
-- Public visitors can read the leaderboard. Only signed-in users can change it.

create table if not exists public.leaderboard_state (
  id bigint primary key,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id),
  constraint single_leaderboard_row check (id = 1)
);

alter table public.leaderboard_state enable row level security;

grant select on public.leaderboard_state to anon, authenticated;
grant insert, update on public.leaderboard_state to authenticated;

drop policy if exists "Anyone can view leaderboard" on public.leaderboard_state;
create policy "Anyone can view leaderboard"
on public.leaderboard_state for select
to anon, authenticated
using (true);

drop policy if exists "Editors can create leaderboard" on public.leaderboard_state;
create policy "Editors can create leaderboard"
on public.leaderboard_state for insert
to authenticated
with check (auth.uid() = updated_by);

drop policy if exists "Editors can update leaderboard" on public.leaderboard_state;
create policy "Editors can update leaderboard"
on public.leaderboard_state for update
to authenticated
using (true)
with check (auth.uid() = updated_by);

-- Enable live updates. This block is safe to run more than once.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'leaderboard_state'
  ) then
    execute 'alter publication supabase_realtime add table public.leaderboard_state';
  end if;
end $$;
