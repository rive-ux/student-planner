# Supabase setup – Student Planner

## 1. Run SQL schema

1. Hap [Supabase Dashboard](https://supabase.com/dashboard) → projekti yt
2. Shko te **SQL Editor**
3. Kopjo dhe ekzekuto skedarin `supabase/schema.sql`

Kjo krijon:
- tabelat (`users`, `courses`, `tasks`, …)
- foreign keys
- RLS + policies (çdo user sheh vetëm të dhënat e veta)
- trigger: kur krijohet user në Auth → shtohet rresht në `public.users`

## 2. Auth settings

Në **Authentication → Providers → Email**:
- Enable Email
- Për testim: çaktivizo **Confirm email** (ose konfirmo emailin nga inbox)

## 3. Flutter

Aplikacioni tani përdor gjithmonë Supabase Auth (jo mock).

```bash
flutter pub get
flutter run -d chrome
```

## Rrjedha

1. Sign up → Auth account + trigger krijon `users`
2. Shto kurse → `courses` me `user_id`
3. Shto detyra → `tasks` me `user_id`
4. Shto nota → `grades` me `user_id`
5. Profili → `users` (name, field_of_study, profile_photo)
6. Logout / login → të dhënat ngarkohen nga databaza

Nëse projekti ekziston tashmë, për tabelën e notave ekzekuto edhe `supabase/add_grades.sql`.
