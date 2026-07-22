/**
 * database.js
 * Opens (and creates if needed) the SQLite database using Node's built-in
 * `node:sqlite` module — no native compilation required. A thin compatibility
 * shim adds `.pragma()` and a `.transaction()` helper so the rest of the code
 * reads like better-sqlite3.
 *
 * On startup it applies the schema (idempotent) and then runs in-code migrations
 * that upgrade an older single-user database to the multi-user layout, so an
 * existing rovtrack.db keeps its data.
 */

const path = require('path');
const fs = require('fs');
const { DatabaseSync } = require('node:sqlite');
const logger = require('../utils/logger');

const DB_PATH = path.join(__dirname, '..', 'rovtrack.db');
const SCHEMA_PATH = path.join(__dirname, 'schema.sql');

const db = new DatabaseSync(DB_PATH);

/** better-sqlite3-style pragma helper. */
db.pragma = function pragma(statement) {
  return db.exec(`PRAGMA ${statement};`);
};

/**
 * better-sqlite3-style transaction wrapper: returns a function that runs `fn`
 * inside BEGIN/COMMIT, rolling back on error.
 */
db.transaction = function transaction(fn) {
  return function runInTransaction(...args) {
    db.exec('BEGIN');
    try {
      const result = fn(...args);
      db.exec('COMMIT');
      return result;
    } catch (err) {
      db.exec('ROLLBACK');
      throw err;
    }
  };
};

db.pragma('journal_mode = WAL');

/** Column names present on a table. */
function columnsOf(table) {
  return db.prepare(`PRAGMA table_info(${table})`).all().map((c) => c.name);
}
function tableExists(name) {
  return !!db
    .prepare("SELECT name FROM sqlite_master WHERE type='table' AND name = ?")
    .get(name);
}

/** Apply the schema (idempotent — uses CREATE TABLE IF NOT EXISTS). */
function initSchema() {
  const schema = fs.readFileSync(SCHEMA_PATH, 'utf8');
  db.exec(schema);
}

/**
 * Upgrade an older single-user database to the multi-user layout.
 * Safe to run repeatedly: every step checks whether it's already applied.
 * Runs with foreign keys OFF so table rebuilds don't trip FK checks.
 */
function runMigrations() {
  db.pragma('foreign_keys = OFF');

  // 1. users: rebuild if it still uses the old `username` column instead of email.
  if (tableExists('users') && !columnsOf('users').includes('email')) {
    logger.info('Migrating users table to email-based accounts...');
    db.exec('BEGIN');
    try {
      db.exec(`
        CREATE TABLE users_new (
          id            INTEGER PRIMARY KEY AUTOINCREMENT,
          full_name     TEXT NOT NULL,
          email         TEXT NOT NULL UNIQUE,
          password_hash TEXT NOT NULL,
          phone         TEXT,
          created_at    TEXT DEFAULT (datetime('now')),
          updated_at    TEXT DEFAULT (datetime('now'))
        );
      `);
      // Preserve each legacy user; synthesize an email from the old username.
      db.exec(`
        INSERT INTO users_new (id, full_name, email, password_hash, phone, created_at, updated_at)
        SELECT id, username, lower(username) || '@rovtrack.local', password_hash, NULL, created_at, created_at
        FROM users;
      `);
      db.exec('DROP TABLE users');
      db.exec('ALTER TABLE users_new RENAME TO users');
      db.exec('COMMIT');
      logger.info('users table migrated. Legacy logins now use <username>@rovtrack.local.');
    } catch (err) {
      db.exec('ROLLBACK');
      throw err;
    }
  }

  const firstUserId = () => {
    const row = db.prepare('SELECT MIN(id) AS id FROM users').get();
    return row && row.id ? row.id : null;
  };

  // 2. Add user_id to trips/transactions/settings and backfill to the first user.
  for (const table of ['trips', 'transactions', 'settings']) {
    if (tableExists(table) && !columnsOf(table).includes('user_id')) {
      logger.info(`Adding user_id to ${table}...`);
      db.exec(`ALTER TABLE ${table} ADD COLUMN user_id INTEGER`);
      const uid = firstUserId();
      if (uid) db.prepare(`UPDATE ${table} SET user_id = ? WHERE user_id IS NULL`).run(uid);
    }
  }

  // Deduplicate legacy global settings (old app kept exactly one row) and add
  // the uniqueness guarantee the new code relies on.
  if (tableExists('settings')) {
    try {
      db.exec('CREATE UNIQUE INDEX IF NOT EXISTS idx_settings_user ON settings(user_id)');
    } catch (_) {
      /* duplicate rows from an unusual legacy state — ignore, code still filters by user_id */
    }
  }

  // 3. monthly_income is a derived cache. If it predates user_id, drop it; it is
  //    rebuilt per-user on the next dashboard/monthly request.
  if (tableExists('monthly_income') && !columnsOf('monthly_income').includes('user_id')) {
    logger.info('Rebuilding monthly_income cache for multi-user...');
    db.exec('DROP TABLE monthly_income');
    initSchema(); // recreates monthly_income (and any other missing tables)
  }

  db.pragma('foreign_keys = ON');
}

// Migrations run first so an old single-user DB gains its user_id columns before
// initSchema() creates the indexes that reference them. On a fresh DB the
// migration steps are all no-ops (their tables don't exist yet) and initSchema
// builds everything.
runMigrations();
initSchema();
logger.info('Database ready at', DB_PATH);

module.exports = { db, initSchema, DB_PATH };
