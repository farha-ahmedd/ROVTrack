# The Pirate Portal 🏴‍☠️

Offshore income and certification tracker for rig / vessel / ROV crew, built
with Flutter and Supabase.

- **Trips** — log offshore rotations (vessel, dates, day rate) and see days at
  sea and income totals.
- **Certificates** — track certs (BOSIET, MIST, medical, passport…) with expiry
  status badges and dashboard alerts before they lapse.
- **Dashboard** — income by currency, total days offshore, ongoing trips, and
  certificates needing attention.
- **Accounts** — real email/password auth via Supabase, with a local
  biometric/PIN app lock on top.

## Architecture

```
lib/
  main.dart                  App entry; initialises Supabase or shows setup screen
  app.dart                   Providers + auth/lock gate + MaterialApp
  config/                    Supabase URL + key configuration
  theme/                     Nautical Material 3 theme + spacing scale
  models/                    Trip, Certificate (immutable, JSON mapping, logic)
  services/                  SupabaseService, AppLockService
  repositories/              Trip/Certificate CRUD over Supabase (RLS-scoped)
  providers/                 Auth, Trip, Certificate, AppLock (ChangeNotifier)
  utils/                     Formatters (currency/date)
  widgets/                   Reusable state views, badges, feedback helpers
  screens/                   auth / lock / home / dashboard / trips /
                             certificates / settings
```

State management is **Provider + repository**. Every async flow drives explicit
loading / empty / error (with retry) / success states.

## Setup

### 1. Create a Supabase project

Sign up at [supabase.com](https://supabase.com) and create a project.

### 2. Create the tables

In the Supabase dashboard: **SQL Editor → New query**, paste the contents of
[`supabase/schema.sql`](supabase/schema.sql), and run it. This creates the
`trips` and `certificates` tables with row-level security so each user only ever
sees their own data.

### 3. Add your API keys

From **Project Settings → API**, copy the **Project URL** and the
**anon / publishable key** (the public client key — *not* the `service_role`
secret). Then either:

- edit `lib/config/supabase_config.dart` and paste them into the two fallback
  constants, **or**
- pass them at run time:

  ```bash
  flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
              --dart-define=SUPABASE_ANON_KEY=your_public_key
  ```

If email confirmation is enabled in Supabase (Authentication → Providers →
Email), new users must confirm via email before signing in. Disable it for a
frictionless demo.

### 4. Run

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter analyze   # no issues
flutter test      # model + widget tests
```
