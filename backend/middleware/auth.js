/**
 * auth.js (middleware)
 * Verifies the JWT stored in the httpOnly `token` cookie.
 * Attaches req.userId on success; otherwise responds 401.
 */

const jwt = require('jsonwebtoken');
const logger = require('../utils/logger');

const JWT_SECRET = process.env.JWT_SECRET || 'dev-insecure-secret-change-me';

if (process.env.NODE_ENV === 'production' && JWT_SECRET === 'dev-insecure-secret-change-me') {
  // Fail loudly rather than sign tokens with a public default secret in prod.
  logger.error('FATAL: JWT_SECRET is not set in production. Set a strong secret in the environment.');
  process.exit(1);
}

function requireAuth(req, res, next) {
  let token = req.cookies && req.cookies.token;
  if (!token) {
    const header = req.headers.authorization;
    if (header && header.startsWith('Bearer ')) {
      token = header.slice(7);
    }
  }
  if (!token) {
    return res.status(401).json({ success: false, error: 'Not authenticated' });
  }
  try {
    const payload = jwt.verify(token, JWT_SECRET);
    req.userId = payload.uid;
    return next();
  } catch (err) {
    logger.warn('JWT verification failed:', err.message);
    return res.status(401).json({ success: false, error: 'Invalid or expired session' });
  }
}

/** Build a signed JWT for a user id. */
function signToken(uid) {
  return jwt.sign({ uid }, JWT_SECRET, { expiresIn: '7d' });
}

/** Standard cookie options for the auth token. */
function cookieOptions() {
  return {
    httpOnly: true,
    sameSite: 'lax',
    secure: process.env.NODE_ENV === 'production',
    maxAge: 7 * 24 * 60 * 60 * 1000,
    path: '/',
  };
}

module.exports = { requireAuth, signToken, cookieOptions, JWT_SECRET };
