-- ROVTrack database schema (multi-user).
-- All monetary values are stored as INTEGER cents to avoid floating-point errors.
-- Every user-owned table carries a user_id FK so accounts are fully isolated.

-- User accounts
CREATE TABLE IF NOT EXISTS users (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  full_name     TEXT NOT NULL,
  email         TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  phone         TEXT,
  created_at    TEXT DEFAULT (datetime('now')),
  updated_at    TEXT DEFAULT (datetime('now'))
);

-- Password reset tokens (single-use, time-limited). token_hash = SHA-256 of the
-- raw token, so the plaintext token is never stored.
CREATE TABLE IF NOT EXISTS password_resets (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash  TEXT NOT NULL,
  expires_at  TEXT NOT NULL,
  used        INTEGER NOT NULL DEFAULT 0,
  created_at  TEXT DEFAULT (datetime('now'))
);

-- Per-user settings (one row per user)
CREATE TABLE IF NOT EXISTS settings (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id          INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  currency         TEXT NOT NULL DEFAULT 'USD',
  currency_symbol  TEXT NOT NULL DEFAULT '$',
  initial_balance  INTEGER NOT NULL DEFAULT 0,  -- stored in cents
  timezone         TEXT NOT NULL DEFAULT 'UTC',
  created_at       TEXT DEFAULT (datetime('now')),
  updated_at       TEXT DEFAULT (datetime('now')),
  UNIQUE(user_id)
);

-- Work trips/contracts
CREATE TABLE IF NOT EXISTS trips (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title       TEXT NOT NULL,
  start_date  TEXT NOT NULL,
  end_date    TEXT,
  is_ongoing  INTEGER NOT NULL DEFAULT 0,
  daily_rate  INTEGER NOT NULL,   -- stored in cents
  allowance   INTEGER DEFAULT 0,  -- stored in cents
  currency    TEXT NOT NULL DEFAULT 'USD',
  notes       TEXT,
  created_at  TEXT DEFAULT (datetime('now')),
  updated_at  TEXT DEFAULT (datetime('now'))
);

-- Computed monthly income records (cached, rebuilt on trip edits)
CREATE TABLE IF NOT EXISTS monthly_income (
  id                 INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id            INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  year               INTEGER NOT NULL,
  month              INTEGER NOT NULL,
  total_working_days INTEGER NOT NULL DEFAULT 0,
  income_from_trips  INTEGER NOT NULL DEFAULT 0,  -- cents
  allowances         INTEGER NOT NULL DEFAULT 0,  -- cents
  total_income       INTEGER NOT NULL DEFAULT 0,  -- cents
  is_credited        INTEGER NOT NULL DEFAULT 0,
  credited_at        TEXT,
  created_at         TEXT DEFAULT (datetime('now')),
  updated_at         TEXT DEFAULT (datetime('now')),
  UNIQUE(user_id, year, month)
);

-- Financial transactions
CREATE TABLE IF NOT EXISTS transactions (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id        INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  amount         INTEGER NOT NULL,  -- stored in cents
  type           TEXT NOT NULL CHECK(type IN ('income_credit','expense','withdrawal','adjustment')),
  category       TEXT NOT NULL,
  description    TEXT,
  date           TEXT NOT NULL,
  linked_trip_id INTEGER REFERENCES trips(id) ON DELETE SET NULL,
  created_at     TEXT DEFAULT (datetime('now')),
  updated_at     TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_trips_user        ON trips(user_id);
CREATE INDEX IF NOT EXISTS idx_transactions_user ON transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_monthly_user      ON monthly_income(user_id);
CREATE INDEX IF NOT EXISTS idx_resets_token      ON password_resets(token_hash);
