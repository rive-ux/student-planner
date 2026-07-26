-- Run this in Supabase SQL Editor if the project already has the base schema.

create table if not exists public.grades (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  course_name text not null,
  assignment_type text not null default 'Exam'
    check (assignment_type in ('Reading', 'Project', 'Exam', 'Quiz', 'Other')),
  grade smallint not null check (grade between 5 and 10),
  created_at timestamptz not null default now()
);

create index if not exists idx_grades_user_id on public.grades(user_id);

alter table public.grades enable row level security;

drop policy if exists "grades_select_own" on public.grades;
create policy "grades_select_own" on public.grades
  for select using (auth.uid() = user_id);

drop policy if exists "grades_insert_own" on public.grades;
create policy "grades_insert_own" on public.grades
  for insert with check (auth.uid() = user_id);

drop policy if exists "grades_update_own" on public.grades;
create policy "grades_update_own" on public.grades
  for update using (auth.uid() = user_id);

drop policy if exists "grades_delete_own" on public.grades;
create policy "grades_delete_own" on public.grades
  for delete using (auth.uid() = user_id);
