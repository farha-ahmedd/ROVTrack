# ROVTrack — Authentication & Multi-User Setup

This document covers the production-style authentication system: how it works, how
to run it in development, and how to move it to production. It applies to both the
**Flutter mobile app** and the **React web client**, which share one backend.

---

## 1. What changed (from demo to production)

The app used to be **single-user**: a one-time "setup" created one account
(`pilot`), all data was global, and the phone could only reach the backend over a
USB cable (`adb reverse` → `localhost`).

It is now a real **multi-user** system:

| Capability | Status |
|---|---|
| Register real accounts (name, email, password, phone) | ✅ |
| Login with email + password | ✅ |
| Logout | ✅ |
| Stay logged in after closing the app (JWT in secure storage) | ✅ |
| Reset password (token-based) | ✅ |
| Per-user data isolation (each account has its own trips/expenses/settings) | ✅ |
| Passwords hashed with **bcrypt** (12 rounds), never stored in plaintext | ✅ |
| Works on a real phone over Wi-Fi (no USB tunnel needed) | ✅ |
| One config value (`API_BASE_URL`) switches local ↔ production | ✅ |

**Backend choice:** the existing **Node.js + Express + SQLite** backend was kept
and extended (it already had bcrypt + JWT). XAMPP/PHP+MySQL was *not* used — it
would have been a full rewrite with a worse deployment story. SQLite needs no
separate database server and the whole backend deploys as a single Node process.

---

## 2. Architecture

```
Flutter app  ─┐                             ┌─ bcrypt password hashing
React web    ─┼─►  Express REST API  ──►  SQLite  ┤─ JWT (7-day) auth
              │    (routes + JWT mw)             └─ per-user rows (user_id FK)
              │
    JWT stored in:
      • Flutter → flutter_secure_storage (Bearer header)
      • Web     → httpOnly cookie
```

Every data table (`trips`, `transactions`, `monthly_income`, `settings`) carries a
`user_id` foreign key, and **every query is scoped to the authenticated user**, so
accounts can never see each other's data.

---

## 3. API reference

Base URL: `http://<host>:4000/api`. All responses use `{ "success": bool, "data"|"error": ... }`.

| Method | Endpoint | Auth | Body | Purpose |
|---|---|---|---|---|
| POST | `/auth/register` | – | `full_name, email, password, phone?, initialBalance?, currencySymbol?` | Create account + settings, returns `{ token, user }` |
| POST | `/auth/login` | – | `email, password` | Returns `{ token, user }` |
| POST | `/auth/logout` | – | – | Clears the auth cookie |
| GET | `/auth/me` | ✅ | – | Current user profile |
| PUT | `/auth/profile` | ✅ | `full_name?, phone?, currentPassword?, newPassword?` | Update profile / change password |
| POST | `/auth/forgot-password` | – | `email` | Issues a single-use reset token (returned in the body in dev; emailed in prod) |
| POST | `/auth/reset-password` | – | `token, password` | Consumes the token, sets a new password |
| GET/POST/PUT/DELETE | `/trips`, `/transactions`, `/monthly`, `/dashboard`, `/settings`, `/reports/summary` | ✅ | – | User-scoped app data |

Status codes: `400` validation, `401` not authenticated / bad credentials,
`404` not found, `409` email already registered, `500` server error.

The token is accepted either as `Authorization: Bearer <token>` (mobile) or the
`token` httpOnly cookie (web).

---

## 4. Database

SQLite file at `backend/rovtrack.db`. Schema in [`backend/db/schema.sql`](backend/db/schema.sql).

- **Fresh install:** the schema is created automatically on first run.
- **Existing (old single-user) DB:** an in-code migration runs on startup
  (`backend/db/database.js` → `runMigrations`). It rebuilds the `users` table to
  email accounts, adds `user_id` to every data table, and assigns existing data to
  the first user — **your old data is preserved**. A legacy `pilot` user becomes
  `pilot@rovtrack.local`.

Tables: `users`, `password_resets`, `settings`, `trips`, `monthly_income`,
`transactions`. Money is stored as integer cents.

**Sample data / demo account** — run the seed script:

```bash
cd backend
npm run seed
# Demo login →  email: demo@rovtrack.com   password: password123
```

> ⚠️ `npm run seed` **wipes** all data and recreates only the demo account.

---

## 5. Running it — development

### 5.1 Start the backend

```bash
cd backend
npm install
cp .env.example .env        # then edit .env (see below)
npm run seed                # optional: demo account + sample data
npm start                   # or: npm run dev  (auto-reload)
```

`.env` values:

```ini
PORT=4000
HOST=0.0.0.0                # exposes the API to your LAN (phones on same Wi-Fi)
NODE_ENV=development
JWT_SECRET=dev-insecure-secret-change-me   # replace for production
CLIENT_ORIGIN=http://localhost:5173        # React dev origin (CORS)
```

The server prints: `ROVTrack API listening on http://0.0.0.0:4000`.

**Find your computer's LAN IP** (the phone needs it):
- Windows: `ipconfig` → "IPv4 Address" (e.g. `192.168.1.120`)
- macOS/Linux: `ifconfig` / `ip addr`

Make sure Windows Firewall allows inbound TCP **4000** (first run usually prompts;
choose *Allow* on Private networks).

### 5.2 Start the React web client

```bash
cd frontend
npm install
npm run dev        # http://localhost:5173  (Vite proxies /api → :4000)
```

### 5.3 Run the Flutter app

The backend URL is **not hardcoded** — pass it with `--dart-define=API_BASE_URL`.
Pick the line that matches how the device reaches your machine:

```bash
cd mobile_app
flutter pub get

# Real phone on the SAME Wi-Fi (recommended — no cable needed):
flutter run --dart-define=API_BASE_URL=http://192.168.1.120:4000/api

# Android emulator (host loopback):
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api

# USB cable (old method): adb reverse tcp:4000 tcp:4000, then:
flutter run --dart-define=API_BASE_URL=http://localhost:4000/api
```

Replace `192.168.1.120` with **your** LAN IP. If you omit `--dart-define`, the app
falls back to the default in
[`mobile_app/lib/core/config/app_config.dart`](mobile_app/lib/core/config/app_config.dart)
— update `_defaultBaseUrl` there once to your LAN IP and you can just run
`flutter run`.

### 5.4 Create a user

Open the app → **Create one / Create account** → fill in name, email, password →
you're in. Or register the demo via `npm run seed`. Registration also works from
the web client at `/register`.

---

## 6. Going to production

The design goal: **switching from local to production only requires changing the
API base URL** (plus a real JWT secret). Nothing else in the app code changes.

### 6.1 Deploy the backend

Any host that runs Node works (Render, Railway, Fly.io, a VPS, etc.). Steps:

1. Set environment variables on the host:
   ```ini
   NODE_ENV=production
   PORT=4000                 # or whatever the host assigns
   JWT_SECRET=<48+ random bytes>   # REQUIRED — the app refuses to start in prod with the default
   CLIENT_ORIGIN=https://app.yourdomain.com
   ```
   Generate a secret:
   ```bash
   node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
   ```
2. Serve it behind **HTTPS** (a reverse proxy such as Nginx/Caddy, or the host's
   built-in TLS). In production the auth cookie is automatically marked `Secure`.
3. (Optional) Move `rovtrack.db` onto a persistent volume, or migrate to Postgres
   later — only `backend/db/database.js` would change.

### 6.2 Point the apps at production — the ONE change

```bash
# Flutter release build:
flutter build apk --dart-define=API_BASE_URL=https://api.yourdomain.com/api

# React: it calls /api on its own origin; deploy it behind the same domain,
# or set the API base in frontend/src/api/client.js if hosted separately.
```

That's the whole switch. No source edits, no rebuild-per-environment beyond the
define.

---

## 7. Security summary

- **Password hashing:** bcrypt, 12 rounds (`backend/routes/auth.js`).
- **SQL injection:** every query uses parameterized prepared statements.
- **Input validation:** name/email/password validated server-side (and client-side);
  email format enforced with a regex.
- **Auth middleware:** all data routes require a valid JWT (`backend/middleware/auth.js`).
- **JWT:** signed, 7-day expiry; prod refuses to boot with the default secret.
- **Password reset tokens:** high-entropy, SHA-256-hashed at rest, single-use, 1-hour expiry.
- **CORS:** configured for the web client; the mobile app uses Bearer tokens.
- **No secrets in source:** URLs, ports, and the JWT secret come from env / dart-define.
- **Local secure storage:** the mobile app stores only the JWT (never the password)
  in `flutter_secure_storage` (Android EncryptedSharedPreferences / iOS Keychain).

---

## 8. Troubleshooting

| Symptom | Cause / Fix |
|---|---|
| App says "Cannot reach the server at http://…" | Backend not running, wrong `API_BASE_URL`, or firewall. Confirm `npm start` is up and the URL matches your LAN IP. |
| Phone can't connect but the laptop browser can | Phone not on the same Wi-Fi, or Windows Firewall is blocking TCP 4000. Allow it for Private networks. |
| `10.0.2.2` works on emulator but `localhost` doesn't | `localhost` on the emulator/phone means the *device*, not your PC. Use the LAN IP (real phone) or `10.0.2.2` (Android emulator). |
| "An account with this email already exists" (409) | Use a different email or sign in. Re-run `npm run seed` to reset the demo DB. |
| Logged out after reopening the app | The stored JWT expired (7 days) or the server was reseeded (invalidates old users). Just log in again. |
| Backend won't start: "JWT_SECRET is not set in production" | You set `NODE_ENV=production` without a real `JWT_SECRET`. Set one (Section 6.1). |
| Android release build has no network | Ensure the `INTERNET` permission and `usesCleartextTraffic="true"` (for http dev servers) are present in `android/app/src/main/AndroidManifest.xml` — they already are. Production over HTTPS doesn't need cleartext. |
| Old `pilot` login stopped working | Multi-user login is by **email**. The migrated legacy account is `pilot@rovtrack.local` (same password). Or use the demo account. |
