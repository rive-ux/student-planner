-- Student Planner - Supabase schema
-- Run this in Supabase SQL Editor

create extension if not exists "pgcrypto";

-- =========================
-- TABLES
-- =========================

create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  email text not null unique,
  field_of_study text,
  profile_photo text,
  created_at timestamptz not null default now()
);

create table if not exists public.courses (
  id bigserial primary key,
  user_id uuid not null references public.users(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now(),
  unique (user_id, name)
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  course_id bigint references public.courses(id) on delete set null,
  title text not null,
  course_name text not null,
  description text,
  deadline timestamptz not null,
  status text not null default 'pending'
    check (status in ('pending', 'completed', 'overdue')),
  priority text not null default 'medium'
    check (priority in ('high', 'medium', 'low')),
  task_type text,
  created_at timestamptz not null default now()
);

create table if not exists public.task_attachments (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  type text not null check (type in ('pdf', 'image', 'link')),
  name text not null,
  path text not null
);

create table if not exists public.study_hours_planned (
  id bigserial primary key,
  user_id uuid not null references public.users(id) on delete cascade,
  day_of_week smallint not null check (day_of_week between 0 and 6),
  hours numeric(4,1) not null default 0,
  unique (user_id, day_of_week)
);

create table if not exists public.study_sessions (
  id bigserial primary key,
  user_id uuid not null references public.users(id) on delete cascade,
  course_name text not null,
  hours numeric(4,1) not null,
  session_date date not null,
  created_at timestamptz not null default now()
);

create table if not exists public.reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  task_id uuid not null references public.tasks(id) on delete cascade,
  deadline timestamptz not null,
  fired_day_before boolean not null default false,
  fired_hour_before boolean not null default false
);

create table if not exists public.user_settings (
  user_id uuid primary key references public.users(id) on delete cascade,
  theme_dark boolean not null default false,
  notifications_enabled boolean not null default true,
  reminder_1_day_before boolean not null default true,
  reminder_1_hour_before boolean not null default true,
  onboarding_seen boolean not null default false
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  title text not null,
  message text not null,
  type text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.grades (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  course_name text not null,
  assignment_type text not null default 'Exam'
    check (assignment_type in ('Reading', 'Project', 'Exam', 'Quiz', 'Other')),
  grade smallint not null check (grade between 5 and 10),
  created_at timestamptz not null default now()
);

-- =========================
-- INDEXES
-- =========================

create index if not exists idx_courses_user_id on public.courses(user_id);
create index if not exists idx_grades_user_id on public.grades(user_id);
create index if not exists idx_tasks_user_id on public.tasks(user_id);
create index if not exists idx_tasks_deadline on public.tasks(deadline);
create index if not exists idx_study_sessions_user_id on public.study_sessions(user_id);
create index if not exists idx_reminders_user_id on public.reminders(user_id);
create index if not exists idx_notifications_user_id on public.notifications(user_id);
create index if not exists idx_notifications_user_unread
  on public.notifications(user_id, is_read, created_at desc);

-- =========================
-- TRIGGER: auth.users -> public.users
-- =========================

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.users (id, name, email, created_at)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)),
    new.email,
    now()
  )
  on conflict (id) do update
    set email = excluded.email,
        name = coalesce(excluded.name, public.users.name);

  insert into public.user_settings (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =========================
-- ROW LEVEL SECURITY
-- =========================

alter table public.users enable row level security;
alter table public.courses enable row level security;
alter table public.tasks enable row level security;
alter table public.task_attachments enable row level security;
alter table public.study_hours_planned enable row level security;
alter table public.study_sessions enable row level security;
alter table public.reminders enable row level security;
alter table public.user_settings enable row level security;
alter table public.notifications enable row level security;
alter table public.grades enable row level security;

-- users
drop policy if exists "users_select_own" on public.users;
create policy "users_select_own" on public.users
  for select using (auth.uid() = id);

drop policy if exists "users_update_own" on public.users;
create policy "users_update_own" on public.users
  for update using (auth.uid() = id);

drop policy if exists "users_insert_own" on public.users;
create policy "users_insert_own" on public.users
  for insert with check (auth.uid() = id);

-- courses
drop policy if exists "courses_select_own" on public.courses;
create policy "courses_select_own" on public.courses
  for select using (auth.uid() = user_id);

drop policy if exists "courses_insert_own" on public.courses;
create policy "courses_insert_own" on public.courses
  for insert with check (auth.uid() = user_id);

drop policy if exists "courses_update_own" on public.courses;
create policy "courses_update_own" on public.courses
  for update using (auth.uid() = user_id);

drop policy if exists "courses_delete_own" on public.courses;
create policy "courses_delete_own" on public.courses
  for delete using (auth.uid() = user_id);

-- tasks
drop policy if exists "tasks_select_own" on public.tasks;
create policy "tasks_select_own" on public.tasks
  for select using (auth.uid() = user_id);

drop policy if exists "tasks_insert_own" on public.tasks;
create policy "tasks_insert_own" on public.tasks
  for insert with check (auth.uid() = user_id);

drop policy if exists "tasks_update_own" on public.tasks;
create policy "tasks_update_own" on public.tasks
  for update using (auth.uid() = user_id);

drop policy if exists "tasks_delete_own" on public.tasks;
create policy "tasks_delete_own" on public.tasks
  for delete using (auth.uid() = user_id);

-- task_attachments (via task ownership)
drop policy if exists "attachments_select_own" on public.task_attachments;
create policy "attachments_select_own" on public.task_attachments
  for select using (
    exists (
      select 1 from public.tasks t
      where t.id = task_id and t.user_id = auth.uid()
    )
  );

drop policy if exists "attachments_insert_own" on public.task_attachments;
create policy "attachments_insert_own" on public.task_attachments
  for insert with check (
    exists (
      select 1 from public.tasks t
      where t.id = task_id and t.user_id = auth.uid()
    )
  );

drop policy if exists "attachments_update_own" on public.task_attachments;
create policy "attachments_update_own" on public.task_attachments
  for update using (
    exists (
      select 1 from public.tasks t
      where t.id = task_id and t.user_id = auth.uid()
    )
  );

drop policy if exists "attachments_delete_own" on public.task_attachments;
create policy "attachments_delete_own" on public.task_attachments
  for delete using (
    exists (
      select 1 from public.tasks t
      where t.id = task_id and t.user_id = auth.uid()
    )
  );

-- study_hours_planned
drop policy if exists "study_hours_select_own" on public.study_hours_planned;
create policy "study_hours_select_own" on public.study_hours_planned
  for select using (auth.uid() = user_id);

drop policy if exists "study_hours_insert_own" on public.study_hours_planned;
create policy "study_hours_insert_own" on public.study_hours_planned
  for insert with check (auth.uid() = user_id);

drop policy if exists "study_hours_update_own" on public.study_hours_planned;
create policy "study_hours_update_own" on public.study_hours_planned
  for update using (auth.uid() = user_id);

drop policy if exists "study_hours_delete_own" on public.study_hours_planned;
create policy "study_hours_delete_own" on public.study_hours_planned
  for delete using (auth.uid() = user_id);

-- study_sessions
drop policy if exists "study_sessions_select_own" on public.study_sessions;
create policy "study_sessions_select_own" on public.study_sessions
  for select using (auth.uid() = user_id);

drop policy if exists "study_sessions_insert_own" on public.study_sessions;
create policy "study_sessions_insert_own" on public.study_sessions
  for insert with check (auth.uid() = user_id);

drop policy if exists "study_sessions_update_own" on public.study_sessions;
create policy "study_sessions_update_own" on public.study_sessions
  for update using (auth.uid() = user_id);

drop policy if exists "study_sessions_delete_own" on public.study_sessions;
create policy "study_sessions_delete_own" on public.study_sessions
  for delete using (auth.uid() = user_id);

-- reminders
drop policy if exists "reminders_select_own" on public.reminders;
create policy "reminders_select_own" on public.reminders
  for select using (auth.uid() = user_id);

drop policy if exists "reminders_insert_own" on public.reminders;
create policy "reminders_insert_own" on public.reminders
  for insert with check (auth.uid() = user_id);

drop policy if exists "reminders_update_own" on public.reminders;
create policy "reminders_update_own" on public.reminders
  for update using (auth.uid() = user_id);

drop policy if exists "reminders_delete_own" on public.reminders;
create policy "reminders_delete_own" on public.reminders
  for delete using (auth.uid() = user_id);

-- user_settings
drop policy if exists "settings_select_own" on public.user_settings;
create policy "settings_select_own" on public.user_settings
  for select using (auth.uid() = user_id);

drop policy if exists "settings_insert_own" on public.user_settings;
create policy "settings_insert_own" on public.user_settings
  for insert with check (auth.uid() = user_id);

drop policy if exists "settings_update_own" on public.user_settings;
create policy "settings_update_own" on public.user_settings
  for update using (auth.uid() = user_id);

-- notifications
drop policy if exists "notifications_select_own" on public.notifications;
create policy "notifications_select_own" on public.notifications
  for select using (auth.uid() = user_id);

drop policy if exists "notifications_insert_own" on public.notifications;
create policy "notifications_insert_own" on public.notifications
  for insert with check (auth.uid() = user_id);

drop policy if exists "notifications_update_own" on public.notifications;
create policy "notifications_update_own" on public.notifications
  for update using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "notifications_delete_own" on public.notifications;
create policy "notifications_delete_own" on public.notifications
  for delete using (auth.uid() = user_id);

-- grades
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

-- Allow authenticated users to permanently delete their own auth account
-- (cascades to public.users and related tables).
create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  delete from auth.users where id = auth.uid();
end;
$$;

revoke all on function public.delete_own_account() from public;
grant execute on function public.delete_own_account() to authenticated;
