/**
 * routes/trips.js
 * CRUD for work trips/contracts, scoped to the authenticated user (req.userId).
 * Every mutation triggers a monthly-income recalc for that user.
 * Money fields (daily_rate, allowance) are dollars at the API boundary, cents in DB.
 */

const express = require('express');
const { db } = require('../db/database');
const { recalcMonthlyIncome } = require('../utils/balanceRecalculator');
const { tripEarnedToDate, tripWorkingDays } = require('../utils/incomeCalculator');
const logger = require('../utils/logger');

const router = express.Router();

/** Convert a DB trip row (cents) into an API trip (dollars + derived fields). */
function toApiTrip(row) {
  return {
    id: row.id,
    title: row.title,
    start_date: row.start_date,
    end_date: row.end_date,
    is_ongoing: !!row.is_ongoing,
    daily_rate: row.daily_rate / 100,
    allowance: (row.allowance || 0) / 100,
    currency: row.currency,
    notes: row.notes,
    working_days: tripWorkingDays(row),
    earned: tripEarnedToDate(row) / 100,
    created_at: row.created_at,
    updated_at: row.updated_at,
  };
}

/** Validate + normalize a trip payload. Returns {error} or {value} (cents). */
function parseTripBody(body) {
  const { title, start_date, end_date, is_ongoing, daily_rate, allowance, currency, notes } = body || {};
  if (!title || !String(title).trim()) return { error: 'Title is required' };
  if (!start_date) return { error: 'Start date is required' };
  const ongoing = is_ongoing ? 1 : 0;
  if (!ongoing && !end_date) return { error: 'A completed trip requires an end date' };
  if (end_date && end_date < start_date) return { error: 'End date cannot be before start date' };
  const rate = Math.round(Number(daily_rate) * 100);
  if (!Number.isFinite(rate) || rate < 0) return { error: 'Daily rate must be a positive number' };
  const allow = Math.round(Number(allowance || 0) * 100);
  if (!Number.isFinite(allow) || allow < 0) return { error: 'Allowance must be a positive number' };
  return {
    value: {
      title: String(title).trim(),
      start_date: String(start_date).slice(0, 10),
      end_date: ongoing ? null : String(end_date).slice(0, 10),
      is_ongoing: ongoing,
      daily_rate: rate,
      allowance: allow,
      currency: currency || 'USD',
      notes: notes ? String(notes) : null,
    },
  };
}

/** GET /api/trips */
router.get('/', (req, res) => {
  const rows = db
    .prepare('SELECT * FROM trips WHERE user_id = ? ORDER BY start_date DESC, id DESC')
    .all(req.userId);
  res.json({ success: true, data: rows.map(toApiTrip) });
});

/** GET /api/trips/:id */
router.get('/:id', (req, res) => {
  const row = db.prepare('SELECT * FROM trips WHERE id = ? AND user_id = ?').get(req.params.id, req.userId);
  if (!row) return res.status(404).json({ success: false, error: 'Trip not found' });
  res.json({ success: true, data: toApiTrip(row) });
});

/** POST /api/trips */
router.post('/', (req, res) => {
  const parsed = parseTripBody(req.body);
  if (parsed.error) return res.status(400).json({ success: false, error: parsed.error });
  const v = parsed.value;
  const result = db
    .prepare(
      `INSERT INTO trips (user_id, title, start_date, end_date, is_ongoing, daily_rate, allowance, currency, notes)
       VALUES (@user_id, @title, @start_date, @end_date, @is_ongoing, @daily_rate, @allowance, @currency, @notes)`
    )
    .run({ ...v, user_id: req.userId });
  recalcMonthlyIncome(db, req.userId);
  const row = db.prepare('SELECT * FROM trips WHERE id = ?').get(result.lastInsertRowid);
  logger.info('Trip created:', v.title);
  res.json({ success: true, data: toApiTrip(row) });
});

/** PUT /api/trips/:id */
router.put('/:id', (req, res) => {
  const existing = db.prepare('SELECT * FROM trips WHERE id = ? AND user_id = ?').get(req.params.id, req.userId);
  if (!existing) return res.status(404).json({ success: false, error: 'Trip not found' });
  const parsed = parseTripBody(req.body);
  if (parsed.error) return res.status(400).json({ success: false, error: parsed.error });
  const v = parsed.value;
  db.prepare(
    `UPDATE trips SET title=@title, start_date=@start_date, end_date=@end_date, is_ongoing=@is_ongoing,
       daily_rate=@daily_rate, allowance=@allowance, currency=@currency, notes=@notes, updated_at=datetime('now')
     WHERE id=@id AND user_id=@user_id`
  ).run({ ...v, id: existing.id, user_id: req.userId });
  recalcMonthlyIncome(db, req.userId);
  const row = db.prepare('SELECT * FROM trips WHERE id = ?').get(existing.id);
  res.json({ success: true, data: toApiTrip(row) });
});

/** DELETE /api/trips/:id */
router.delete('/:id', (req, res) => {
  const existing = db.prepare('SELECT * FROM trips WHERE id = ? AND user_id = ?').get(req.params.id, req.userId);
  if (!existing) return res.status(404).json({ success: false, error: 'Trip not found' });
  db.prepare('DELETE FROM trips WHERE id = ? AND user_id = ?').run(existing.id, req.userId);
  recalcMonthlyIncome(db, req.userId);
  res.json({ success: true, data: { id: existing.id } });
});

module.exports = router;
