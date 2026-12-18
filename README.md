# 💳 Personal Finance & Expense Tracker (Flutter Capstone Project)

A modern cross-platform mobile application for tracking personal finance,
cards, and daily expenses. Built with Flutter & Dart.

## Features

- Authentication with registration and login screens
- Main feed, dashboard, card details, and responsive layouts
- Catalog favorites, notes, shopping cart, and theme preferences
- Camera and location utilities

## Stack and architecture

- Flutter SDK (Material 3 UI), Dart (Sound Null Safety)
- Provider for catalog, cart, and theme state
- Bloc/Cubit for authentication and the separate shopping cart
- SharedPreferences for theme preferences and notes
- Hosted Supabase for authentication and the public catalog feed

## Supabase setup

The app uses Supabase for authentication and the public catalog. Notes and
theme preferences remain in local SharedPreferences. The separate Fake Store
demo and cart are unchanged.

1. Create a project at [supabase.com](https://supabase.com/).
2. In the project's **SQL Editor**, run
   `supabase/migrations/20261212000000_initial_schema.sql`.
3. Apply `supabase/migrations/20261213010000_profile_email_admin.sql` in the
   SQL Editor. It backfills profile emails, keeps them synchronized with Auth,
   and explicitly prevents clients from writing profile fields.
4. In **Project Settings → API**, copy the Project URL and the publishable key
   (`sb_publishable_...`). Never use a `service_role` key in the app. Copy
   `supabase_config.example.json` to `supabase_config.json` and fill in the
   values locally.

   ```powershell
   flutter run --dart-define-from-file=supabase_config.json
   ```

   `supabase_config.json` is ignored by Git. It contains only the Project URL
   and client publishable key; do not put privileged server keys there.
5. Create a separate account in **Authentication → Users → Add user** (or
   register through the app and confirm its email). The trigger creates its
   profile with role `customer`; the app never accepts a role from the user.
   To appoint that account administrator, run this in the SQL Editor as the
   trusted project owner:

   ```sql
   update public.profiles
   set role = 'admin'
   where lower(email) = lower('admin@example.com')
   returning role;
   ```

   Confirm the result is `admin`. Then sign out of the app and sign in again:
   the client reads the profile from PostgreSQL after authentication and must
   reload the role from the server. If profile loading fails, admin access
   remains disabled.

   All users can read the public catalog and images; each signed-in user can
   read only their own profile. Customers cannot create, edit, or delete
   catalog items or upload images. Admins can manage catalog items and images;
   PostgreSQL RLS and Storage policies enforce these permissions even if a
   client bypasses the UI. Never put a `service_role` key in the Flutter app.
