-- Run this in the Supabase SQL Editor for the project used by this app.
-- This script also upgrades an existing installation of the guessing game.
create extension if not exists pgcrypto;

create table if not exists public.rounds (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 1 and 60),
  active boolean not null default true,
  show_previous_averages boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.instructors (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.rounds(id) on delete cascade,
  first_name text not null check (length(trim(first_name)) between 1 and 40),
  last_initial text not null check (last_initial ~ '^[A-Za-z]$'),
  student_number text not null check (length(trim(student_number)) between 1 and 30),
  guess numeric not null,
  created_at timestamptz not null default now(),
  unique (round_id, student_number)
);

-- Add fields to databases created with earlier versions of this app.
alter table public.rounds add column if not exists show_previous_averages boolean not null default false;
alter table public.submissions add column if not exists first_name text;
alter table public.submissions add column if not exists last_initial text;

alter table public.rounds enable row level security;
alter table public.submissions enable row level security;
alter table public.instructors enable row level security;

revoke all on table public.instructors from anon, authenticated;
revoke all on table public.rounds from anon, authenticated;
revoke all on table public.submissions from anon, authenticated;
grant select on public.rounds to anon, authenticated;
grant insert, update, delete on public.rounds to authenticated;
grant select on public.submissions to authenticated;

create or replace function public.is_game_instructor()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.instructors where user_id = auth.uid()
  )
$$;
revoke all on function public.is_game_instructor() from public, anon;
grant execute on function public.is_game_instructor() to authenticated;

drop policy if exists "Students can read active rounds" on public.rounds;
create policy "Students can read active rounds"
on public.rounds for select to anon
using (active = true);

drop policy if exists "Instructor can manage rounds" on public.rounds;
create policy "Instructor can manage rounds"
on public.rounds for all to authenticated
using (public.is_game_instructor()) with check (public.is_game_instructor());

drop policy if exists "Students can submit to active rounds" on public.submissions;
drop policy if exists "Students can update their guess in active rounds" on public.submissions;
drop policy if exists "Instructor can view and manage submissions" on public.submissions;
drop policy if exists "Instructor can view submissions" on public.submissions;
create policy "Instructor can view submissions"
on public.submissions for select to authenticated
using (public.is_game_instructor());

drop function if exists public.submit_guess(uuid, text, numeric);
drop function if exists public.submit_guess(uuid, text, text, text, numeric);
drop function if exists public.submit_guess(uuid, text, text, text, numeric, numeric);
create or replace function public.submit_guess(
  p_round_id uuid,
  p_first_name text,
  p_last_initial text,
  p_student_number text,
  p_guess numeric
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if length(trim(coalesce(p_first_name, ''))) not between 1 and 40 then
    raise exception 'Enter a first name between 1 and 40 characters.';
  end if;
  if trim(coalesce(p_last_initial, '')) !~ '^[A-Za-z]$' then
    raise exception 'Enter one letter for your last initial.';
  end if;
  if length(trim(coalesce(p_student_number, ''))) not between 1 and 30 then
    raise exception 'Enter a student ID between 1 and 30 characters.';
  end if;
  if not exists (select 1 from public.rounds where id = p_round_id and active = true) then
    raise exception 'This round is closed or unavailable.';
  end if;
  if p_guess is null or p_guess < 0 or p_guess > 100 then
    raise exception 'Enter a guess from 0 to 100.';
  end if;

  insert into public.submissions (round_id, first_name, last_initial, student_number, guess)
  values (p_round_id, trim(p_first_name), upper(trim(p_last_initial)), trim(p_student_number), p_guess)
  on conflict (round_id, student_number) do nothing;

  if not found then
    raise exception using
      message = 'This student ID has already been used for this round.',
      errcode = '23505';
  end if;

  return true;
end;
$$;

create or replace function public.get_previous_round_averages(p_round_id uuid)
returns table(round_name text, average_guess numeric)
language sql
security definer
set search_path = public, pg_temp
as $$
  select previous_round.name, avg(submission.guess)::numeric
  from public.rounds current_round
  join public.rounds previous_round
    on previous_round.active = false
   and previous_round.created_at < current_round.created_at
  join public.submissions submission on submission.round_id = previous_round.id
  where current_round.id = p_round_id
    and current_round.active = true
    and current_round.show_previous_averages = true
  group by previous_round.id, previous_round.name, previous_round.created_at
  order by previous_round.created_at
$$;

revoke all on function public.submit_guess(uuid, text, text, text, numeric) from public;
grant execute on function public.submit_guess(uuid, text, text, text, numeric) to anon, authenticated;
revoke all on function public.get_previous_round_averages(uuid) from public;
grant execute on function public.get_previous_round_averages(uuid) to anon, authenticated;

-- Create the instructor user in Supabase Authentication before using the dashboard.
-- Keep public sign ups disabled. Then add that user's UUID from Auth Users with:
-- insert into public.instructors (user_id) values ('AUTH_USER_UUID');
-- Only UUIDs listed in public.instructors can manage rounds or read submissions.
-- The public anon key is safe to embed in the site.
