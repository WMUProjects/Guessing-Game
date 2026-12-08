-- Run this in the Supabase SQL Editor for the project used by this app.
-- This script also upgrades an existing installation of the guessing game.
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
  first_name text not null check (length(trim(first_name)) between 1 and 40),
  last_initial text not null check (last_initial ~ '^[A-Za-z]$'),
  student_number text not null check (length(trim(student_number)) between 1 and 30),
  guess numeric not null,
  created_at timestamptz not null default now(),
  unique (round_id, student_number)
);

-- Add the name fields to databases created with an earlier version of this app.
alter table public.submissions add column if not exists first_name text;
alter table public.submissions add column if not exists last_initial text;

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
drop policy if exists "Students can update their guess in active rounds" on public.submissions;
drop policy if exists "Instructor can view and manage submissions" on public.submissions;
create policy "Instructor can view and manage submissions"
on public.submissions for all to authenticated
using (true) with check (true);

grant select on public.rounds to anon, authenticated;
grant insert, update, delete on public.rounds to authenticated;
grant select, insert, update, delete on public.submissions to authenticated;

drop function if exists public.submit_guess(uuid, text, numeric);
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
  if p_guess is null then
    raise exception 'Enter a numeric guess.';
  end if;
  if not exists (select 1 from public.rounds where id = p_round_id and active = true) then
    raise exception 'This round is closed or unavailable.';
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

revoke all on function public.submit_guess(uuid, text, text, text, numeric) from public;
grant execute on function public.submit_guess(uuid, text, text, text, numeric) to anon, authenticated;

-- Create the instructor user in Supabase Authentication before using the dashboard.
-- Keep public sign ups disabled. Students can submit guesses, but only the authenticated
-- instructor can read the submissions table. The public anon key is safe to embed in the site.
