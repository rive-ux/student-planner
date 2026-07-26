-- Update grades assignment types to match the app
-- (Reading, Project, Exam, Quiz, Other)

alter table public.grades
  drop constraint if exists grades_assignment_type_check;

alter table public.grades
  add constraint grades_assignment_type_check
  check (assignment_type in ('Reading', 'Project', 'Exam', 'Quiz', 'Other'));
