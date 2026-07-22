# ROVTrack Mobile App

A Flutter mobile application for ROV (Remote Operated Vehicle) contractors to track work trips, income, expenses, and financial balance. Built to work with the existing ROVTrack backend.

## Architecture

### State Management: Riverpod
Chosen over Provider and Bloc because:
- **Better async support** — `AsyncNotifier` and `FutureProvider` handle loading/error/data states natively
- **Dependency injection** — providers can depend on each other without BuildContext
- **Lighter than Bloc** — this app has moderate complexity; Bloc's event/state classes would be overkill
- **Auto-dispose** — providers clean up when no longer used

### Project Structure: Feature-First
```
lib/
├── core/               # Shared infrastructure
│   ├── constants/      # API routes, app constants
│   ├── network/        # Dio client, API wrapper
│   ├── storage/        # Secure token storage
│   ├── theme/          # Material 3 dark theme
│   ├── utils/          # Formatters
│   └── widgets/        # Reusable UI components
├── features/           # Feature modules
│   ├── auth/           # Login, setup, auth state
│   ├── dashboard/      # KPIs, charts, salary alert
│   ├── trips/          # Trip CRUD
│   ├── transactions/   # Transaction CRUD + filters
│   ├── monthly/        # Monthly income + credit
│   ├── reports/        # Financial summary + share
│   └── settings/       # App settings + logout
├── routing/            # GoRouter + bottom nav shell
└── main.dart
```

## API Mapping

| Mobile Screen | Backend Endpoint | Website Page |
|---|---|---|
| Login | `POST /api/auth/login` | Login.jsx |
| Setup | `POST /api/auth/setup` | Setup.jsx |
| Dashboard | `GET /api/dashboard` | Dashboard.jsx |
| Dashboard salary credit | `POST /api/monthly/:y/:m/credit` | Dashboard.jsx |
| Trips list | `GET /api/trips` | Trips.jsx |
| Trip create/edit | `POST/PUT /api/trips` | Trips.jsx |
| Trip delete | `DELETE /api/trips/:id` | Trips.jsx |
| Transactions list | `GET /api/transactions` | Transactions.jsx |
| Transaction create/edit | `POST/PUT /api/transactions` | Transactions.jsx |
| Transaction delete | `DELETE /api/transactions/:id` | Transactions.jsx |
| Monthly income | `GET /api/monthly` | Reports.jsx |
| Reports | `GET /api/reports/summary` | Reports.jsx |
| Settings | `GET/PUT /api/settings` | Settings.jsx |

## Backend Changes

Two backward-compatible changes were made to the backend:

1. **Bearer token support** (`backend/middleware/auth.js`): The auth middleware now accepts `Authorization: Bearer <token>` headers in addition to httpOnly cookies. Mobile apps can't use httpOnly cookies, so this was necessary.

2. **Token in response body** (`backend/routes/auth.js`): Login and setup endpoints now include the JWT `token` in the response body alongside the existing cookie. The web frontend ignores this field; the mobile app stores it securely.

3. **CORS update** (`backend/server.js`): The CORS config now accepts requests from any origin (mobile apps don't have a fixed origin).

## Setup

### Prerequisites
- Flutter SDK 3.2+ ([install](https://docs.flutter.dev/get-started/install))
- The ROVTrack backend running on port 4000

### Configuration
Edit the API base URL in `lib/core/constants/api_constants.dart`:
```dart
// Android emulator → host machine
static const String baseUrl = 'http://10.0.2.2:4000/api';

// iOS simulator → host machine
// static const String baseUrl = 'http://localhost:4000/api';

// Physical device → your machine's LAN IP
// static const String baseUrl = 'http://192.168.1.X:4000/api';
```

### Run
```bash
cd mobile_app
flutter pub get
flutter run
```

### Build
```bash
# Android APK
flutter build apk --release

# iOS
flutter build ios --release
```

## Features

- **Dashboard** — KPI cards, income vs expense chart, balance trend (90 days), expense donut, recent transactions, active trips, salary credit alert
- **Trips** — Full CRUD with date pickers, ongoing toggle, daily rate + allowance
- **Transactions** — Full CRUD with type/category/month/year filters, linked trip support
- **Monthly Income** — View computed monthly records, credit salary for past months
- **Reports** — Financial summary with share functionality
- **Settings** — Currency, initial balance, timezone, sign out
- **Auth** — Login, first-time setup flow, secure token storage

## Assumptions

- Single-user app (matches the website's single-user design)
- Dark theme only (matches the website's deep-sea aesthetic)
- Currency symbol is used globally from settings
- All monetary values are dollars at the API boundary (cents in DB, converted by backend)
- Export (PDF/Excel) is replaced by a text-based share on mobile (native share sheet)
