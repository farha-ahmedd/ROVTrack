/**
 * routes/settings.js
 * Read/update the authenticated user's settings row (currency, symbol, initial
 * balance, timezone). initial_balance is dollars at the boundary, cents in DB.
 */

const express = require('express');
const { db } = require('../db/database');
const logger = require('../utils/logger');

const router = express.Router();

function toApiSettings(row) {
  return {
    id: row.id,
    currency: row.currency,
    currency_symbol: row.currency_symbol,
    initial_balance: row.initial_balance / 100,
    timezone: row.timezone,
    updated_at: row.updated_at,
  };
}

/** Ensure the user has a settings row (defensive — register creates one). */
function ensureUserSettings(userId) {
  let row = db.prepare('SELECT * FROM settings WHERE user_id = ?').get(userId);
  if (!row) {
    db.prepare(
      `INSERT INTO settings (user_id, currency, currency_symbol, initial_balance, timezone)
       VALUES (?, 'USD', '$', 0, 'UTC')`
    ).run(userId);
    row = db.prepare('SELECT * FROM settings WHERE user_id = ?').get(userId);
  }
  return row;
}

/** GET /api/settings */
router.get('/', (req, res) => {
  const row = ensureUserSettings(req.userId);
  res.json({ success: true, data: toApiSettings(row) });
});

/** PUT /api/settings */
router.put('/', (req, res) => {
  const row = ensureUserSettings(req.userId);

  const { currency, currency_symbol, initial_balance, timezone } = req.body || {};
  const balanceCents =
    initial_balance === undefined ? row.initial_balance : Math.round(Number(initial_balance) * 100);
  if (!Number.isFinite(balanceCents)) {
    return res.status(400).json({ success: false, error: 'Invalid initial balance' });
  }

  db.prepare(
    `UPDATE settings SET currency=?, currency_symbol=?, initial_balance=?, timezone=?, updated_at=datetime('now')
     WHERE id=? AND user_id=?`
  ).run(
    currency || row.currency,
    currency_symbol || row.currency_symbol,
    balanceCents,
    timezone || row.timezone,
    row.id,
    req.userId
  );
  logger.info('Settings updated for user', req.userId);
  const updated = db.prepare('SELECT * FROM settings WHERE id = ?').get(row.id);
  res.json({ success: true, data: toApiSettings(updated) });
});

module.exports = router;
