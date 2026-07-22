/**
 * routes/auth.js
 * Multi-user authentication: register, login, logout, profile, and password reset.
 * Passwords are hashed with bcrypt (12 rounds). A JWT is returned in the JSON body
 * (for the mobile app's secure storage) and also set as an httpOnly cookie (for the
 * web client). All inputs are validated; all queries are parameterized.
 */

const crypto = require('crypto');
const express = require('express');
const bcrypt = require('bcryptjs');
const { db } = require('../db/database');
const { signToken, cookieOptions, requireAuth } = require('../middleware/auth');
const logger = require('../utils/logger');

const router = express.Router();
const SALT_ROUNDS = 12;
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const RESET_TTL_MS = 60 * 60 * 1000; // 1 hour

/** Shape a DB user row for API responses (never leaks password_hash). */
function toApiUser(row) {
  return {
    id: row.id,
    full_name: row.full_name,
    email: row.email,
    phone: row.phone,
    created_at: row.created_at,
    updated_at: row.updated_at,
  };
}

/** Issue a token, set the cookie, and return the standard auth payload. */
function authSuccess(res, user) {
  const token = signToken(user.id);
  res.cookie('token', token, cookieOptions());
  return res.json({ success: true, data: { token, user: toApiUser(user) } });
}

/** POST /api/auth/register — create a new account + its settings row. */
router.post('/register', (req, res) => {
  try {
    const { full_name, email, password, phone, initialBalance, currency, currencySymbol } =
      req.body || {};

    if (!full_name || String(full_name).trim().length < 2) {
      return res.status(400).json({ success: false, error: 'Full name is required' });
    }
    if (!email || !EMAIL_RE.test(String(email).trim())) {
      return res.status(400).json({ success: false, error: 'A valid email is required' });
    }
    if (!password || String(password).length < 6) {
      return res.status(400).json({ success: false, error: 'Password must be at least 6 characters' });
    }
    const balanceCents = Math.round(Number(initialBalance || 0) * 100);
    if (!Number.isFinite(balanceCents)) {
      return res.status(400).json({ success: false, error: 'Invalid initial balance' });
    }

    const normalizedEmail = String(email).trim().toLowerCase();
    const existing = db.prepare('SELECT id FROM users WHERE email = ?').get(normalizedEmail);
    if (existing) {
      return res.status(409).json({ success: false, error: 'An account with this email already exists' });
    }

    const hash = bcrypt.hashSync(String(password), SALT_ROUNDS);

    const createUser = db.transaction(() => {
      const result = db
        .prepare('INSERT INTO users (full_name, email, password_hash, phone) VALUES (?, ?, ?, ?)')
        .run(String(full_name).trim(), normalizedEmail, hash, phone ? String(phone).trim() : null);
      const uid = result.lastInsertRowid;
      db.prepare(
        `INSERT INTO settings (user_id, currency, currency_symbol, initial_balance, timezone)
         VALUES (?, ?, ?, ?, 'UTC')`
      ).run(uid, currency || 'USD', currencySymbol || '$', balanceCents);
      return uid;
    });
    const uid = createUser();

    const user = db.prepare('SELECT * FROM users WHERE id = ?').get(uid);
    logger.info('New account registered:', normalizedEmail);
    return authSuccess(res, user);
  } catch (err) {
    logger.error('Register error:', err.message);
    return res.status(500).json({ success: false, error: 'Registration failed' });
  }
});

/** POST /api/auth/login — email + password. */
router.post('/login', (req, res) => {
  try {
    const { email, password } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ success: false, error: 'Email and password are required' });
    }
    const user = db
      .prepare('SELECT * FROM users WHERE email = ?')
      .get(String(email).trim().toLowerCase());
    if (!user || !bcrypt.compareSync(String(password), user.password_hash)) {
      return res.status(401).json({ success: false, error: 'Invalid email or password' });
    }
    logger.info('Login:', user.email);
    return authSuccess(res, user);
  } catch (err) {
    logger.error('Login error:', err.message);
    return res.status(500).json({ success: false, error: 'Login failed' });
  }
});

/** POST /api/auth/logout */
router.post('/logout', (req, res) => {
  res.clearCookie('token', { ...cookieOptions(), maxAge: undefined });
  res.json({ success: true, data: { loggedOut: true } });
});

/** GET /api/auth/me — protected; returns the current user. */
router.get('/me', requireAuth, (req, res) => {
  const user = db.prepare('SELECT * FROM users WHERE id = ?').get(req.userId);
  if (!user) return res.status(404).json({ success: false, error: 'User not found' });
  res.json({ success: true, data: toApiUser(user) });
});

/** PUT /api/auth/profile — protected; update full_name / phone (and optionally password). */
router.put('/profile', requireAuth, (req, res) => {
  try {
    const user = db.prepare('SELECT * FROM users WHERE id = ?').get(req.userId);
    if (!user) return res.status(404).json({ success: false, error: 'User not found' });

    const { full_name, phone, currentPassword, newPassword } = req.body || {};

    let passwordHash = user.password_hash;
    if (newPassword !== undefined && newPassword !== null && String(newPassword) !== '') {
      if (String(newPassword).length < 6) {
        return res.status(400).json({ success: false, error: 'New password must be at least 6 characters' });
      }
      if (!currentPassword || !bcrypt.compareSync(String(currentPassword), user.password_hash)) {
        return res.status(400).json({ success: false, error: 'Current password is incorrect' });
      }
      passwordHash = bcrypt.hashSync(String(newPassword), SALT_ROUNDS);
    }

    const name = full_name !== undefined ? String(full_name).trim() : user.full_name;
    if (!name || name.length < 2) {
      return res.status(400).json({ success: false, error: 'Full name is required' });
    }
    const newPhone = phone !== undefined ? (phone ? String(phone).trim() : null) : user.phone;

    db.prepare(
      `UPDATE users SET full_name = ?, phone = ?, password_hash = ?, updated_at = datetime('now')
       WHERE id = ?`
    ).run(name, newPhone, passwordHash, user.id);

    const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(user.id);
    res.json({ success: true, data: toApiUser(updated) });
  } catch (err) {
    logger.error('Profile update error:', err.message);
    res.status(500).json({ success: false, error: 'Profile update failed' });
  }
});

/**
 * POST /api/auth/forgot-password — issue a single-use reset token.
 * Always responds with a generic message so it can't be used to probe which
 * emails exist. In non-production it also returns the token in the response
 * (there is no email service wired up); in production you would email it instead.
 */
router.post('/forgot-password', (req, res) => {
  try {
    const { email } = req.body || {};
    if (!email || !EMAIL_RE.test(String(email).trim())) {
      return res.status(400).json({ success: false, error: 'A valid email is required' });
    }
    const user = db
      .prepare('SELECT * FROM users WHERE email = ?')
      .get(String(email).trim().toLowerCase());

    const payload = { message: 'If that email is registered, a reset link has been generated.' };

    if (user) {
      const token = crypto.randomBytes(32).toString('hex');
      const tokenHash = crypto.createHash('sha256').update(token).digest('hex');
      const expiresAt = new Date(Date.now() + RESET_TTL_MS).toISOString();
      db.prepare(
        'INSERT INTO password_resets (user_id, token_hash, expires_at) VALUES (?, ?, ?)'
      ).run(user.id, tokenHash, expiresAt);
      logger.info('Password reset requested for', user.email);
      if (process.env.NODE_ENV !== 'production') {
        payload.resetToken = token; // dev convenience only
        payload.expiresAt = expiresAt;
      }
    }
    res.json({ success: true, data: payload });
  } catch (err) {
    logger.error('Forgot-password error:', err.message);
    res.status(500).json({ success: false, error: 'Could not process request' });
  }
});

/** POST /api/auth/reset-password — consume a token and set a new password. */
router.post('/reset-password', (req, res) => {
  try {
    const { token, password } = req.body || {};
    if (!token) return res.status(400).json({ success: false, error: 'Reset token is required' });
    if (!password || String(password).length < 6) {
      return res.status(400).json({ success: false, error: 'Password must be at least 6 characters' });
    }
    const tokenHash = crypto.createHash('sha256').update(String(token)).digest('hex');
    const row = db
      .prepare(
        `SELECT * FROM password_resets
         WHERE token_hash = ? AND used = 0 AND expires_at > datetime('now')
         ORDER BY id DESC LIMIT 1`
      )
      .get(tokenHash);
    if (!row) {
      return res.status(400).json({ success: false, error: 'Invalid or expired reset token' });
    }

    const hash = bcrypt.hashSync(String(password), SALT_ROUNDS);
    const apply = db.transaction(() => {
      db.prepare(
        `UPDATE users SET password_hash = ?, updated_at = datetime('now') WHERE id = ?`
      ).run(hash, row.user_id);
      db.prepare('UPDATE password_resets SET used = 1 WHERE id = ?').run(row.id);
    });
    apply();

    logger.info('Password reset completed for user', row.user_id);
    res.json({ success: true, data: { reset: true } });
  } catch (err) {
    logger.error('Reset-password error:', err.message);
    res.status(500).json({ success: false, error: 'Could not reset password' });
  }
});

module.exports = router;
