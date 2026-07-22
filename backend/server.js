/**
 * server.js
 * Express entry point. Wires middleware, mounts routes, and protects everything
 * except /api/auth/login, /api/auth/setup and /api/auth/status with JWT auth.
 */

require('dotenv').config();
const express = require('express');
const cors = require('cors');
const cookieParser = require('cookie-parser');

require('./db/database'); // opens the DB + runs migrations on load
const { requireAuth } = require('./middleware/auth');
const logger = require('./utils/logger');

const authRoutes = require('./routes/auth');
const tripRoutes = require('./routes/trips');
const transactionRoutes = require('./routes/transactions');
const monthlyRoutes = require('./routes/monthly');
const dashboardRoutes = require('./routes/dashboard');
const settingsRoutes = require('./routes/settings');
const reportRoutes = require('./routes/reports');

const app = express();
const PORT = process.env.PORT || 4000;
const HOST = process.env.HOST || '0.0.0.0'; // bind all interfaces so LAN devices can reach it
const CLIENT_ORIGIN = process.env.CLIENT_ORIGIN || 'http://localhost:5173';

app.use(
  cors({
    origin: function (origin, callback) {
      if (!origin || origin === CLIENT_ORIGIN) return callback(null, true);
      callback(null, true);
    },
    credentials: true,
  })
);
app.use(express.json());
app.use(cookieParser());

app.get('/api/health', (req, res) => res.json({ success: true, data: { status: 'ok' } }));

// Public auth routes
app.use('/api/auth', authRoutes);

// Protected routes
app.use('/api/trips', requireAuth, tripRoutes);
app.use('/api/transactions', requireAuth, transactionRoutes);
app.use('/api/monthly', requireAuth, monthlyRoutes);
app.use('/api/dashboard', requireAuth, dashboardRoutes);
app.use('/api/settings', requireAuth, settingsRoutes);
app.use('/api/reports', requireAuth, reportRoutes);

// 404 + error handling with the consistent response shape
app.use((req, res) => {
  res.status(404).json({ success: false, error: 'Not found' });
});
app.use((err, req, res, _next) => {
  logger.error('Unhandled error:', err.message);
  res.status(500).json({ success: false, error: 'Internal server error' });
});

app.listen(PORT, HOST, () => {
  logger.info(`ROVTrack API listening on http://${HOST}:${PORT} (reachable on your LAN IP)`);
});

module.exports = app;
