-- Run this in the Supabase SQL Editor for the project used by this app.
create extension if not exists pgcrypto;

create table if not exists public.rounds (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 1 and 60),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.rounds(id) on delete cascade,
  student_number text not null check (length(trim(student_number)) between 1 and 30),
  guess numeric not null,
  created_at timestamptz not null default now(),
  unique (round_id, student_number)
);

alter table public.rounds enable row level security;
alter table public.submissions enable row level security;

drop policy if exists "Students can read active rounds" on public.rounds;
create policy "Students can read active rounds"
on public.rounds for select to anon
using (active = true);

drop policy if exists "Instructor can manage rounds" on public.rounds;
create policy "Instructor can manage rounds"
on public.rounds for all to authenticated
using (true) with check (true);

drop policy if exists "Students can submit to active rounds" on public.submissions;
create policy "Students can submit to active rounds"
on public.submissions for insert to anon
with check (exists (select 1 from public.rounds r where r.id = round_id and r.active = true));

drop policy if exists "Students can update their guess in active rounds" on public.submissions;
create policy "Students can update their guess in active rounds"
on public.submissions for update to anon
using (exists (select 1 from public.rounds r where r.id = round_id and r.active = true))
with check (exists (select 1 from public.rounds r where r.id = round_id and r.active = true));

drop policy if exists "Instructor can view and manage submissions" on public.submissions;
create policy "Instructor can view and manage submissions"
on public.submissions for all to authenticated
using (true) with check (true);

grant select on public.rounds to anon, authenticated;
grant insert, update, delete on public.rounds to authenticated;
grant insert, update on public.submissions to anon;
grant select, insert, update, delete on public.submissions to authenticated;

-- Create the instructor user in Supabase Authentication before using the dashboard.
-- Keep public sign ups disabled. The public anon key is safe to use in this static app
-- because row level security limits anonymous access to active rounds and submissions.