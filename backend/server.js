require('dotenv').config();
const logger = require('./utils/logger');
const REQUIRED_ENV = ['JWT_SECRET', 'JWT_REFRESH_SECRET', 'MONGO_URI', 'ADMIN_SECRET', 'ADMIN_EMAILS'];
const MISSING = REQUIRED_ENV.filter(k => !process.env[k] ||
  process.env[k].includes('your-') ||
  process.env[k].includes('example.com'));
if (MISSING.length > 0) {
  logger.error('FATAL: Missing or placeholder env vars:', MISSING.join(', '));
  process.exit(1);
}
const os = require('os');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const http = require('http');

const authRoutes = require('./routes/auth');
const rideRoutes = require('./routes/rides');
const adminRoutes = require('./routes/admin');
const { globalLimiter, rideLimiter } = require('./middleware/rateLimits');
const { corsOrigin } = require('./utils/origins');
const { sweepRides } = require('./utils/rideSweeper');

const app = express();
app.set('trust proxy', 1); // Trust first proxy (Render) to fix IP rate limiting
const server = http.createServer(app);

// ── Security headers ────────────────────────────────────────────────────────
app.use(helmet({
  contentSecurityPolicy: {
    directives: {
      defaultSrc: ["'self'"],
      scriptSrc: ["'self'"],
      objectSrc: ["'none'"],
      upgradeInsecureRequests: [],
    },
  },
  hsts: { maxAge: 31536000, includeSubDomains: true },
  noSniff: true,
  frameguard: { action: 'deny' },
}));

// ── CORS — strict check against ALLOWED_ORIGIN ──────────────────────────────
app.use(cors({
  origin: corsOrigin,
  methods: ['GET', 'POST', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
  credentials: true,
}));

// Disable caching for all API routes to prevent Flutter Web aggressive caching
app.use('/api', (req, res, next) => {
  res.set('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
  res.set('Pragma', 'no-cache');
  res.set('Expires', '0');
  res.set('Surrogate-Control', 'no-store');
  next();
});

// ── Request logging ─────────────────────────────────────────────────────────
// Paths contain email addresses and searches contain exact locations: log neither.
morgan.token('url', (req) => req.originalUrl.split('?')[0].replace(/[^/]+(@|%40)[^/]+/gi, ':email'));
app.use(morgan('dev', {
  skip: (req) => req.path === '/health' || process.env.NODE_ENV === 'test',
}));

// ── Rate limiting — before parsing, so floods cost as little as possible ────
app.use(globalLimiter);

// ── Body parsing — 1 MB is sufficient for route payloads ───────────────────
const parseJson = express.json({ limit: '1mb' });
app.use((req, res, next) => {
  // ID photos are bigger; their route parses them after checking the login.
  if (/^\/api\/auth\/user\/[^/]+\/upload-id\/?$/.test(req.path)) return next();
  parseJson(req, res, (err) => {
    req.body ??= {};
    next(err);
  });
});

// ── Setup Socket.IO ─────────────────────────────────────────────────────────
const socketHelpers = require('./config/socket')(server, app);
const { io } = socketHelpers;

const PORT = process.env.PORT || 5001;

// ── Connect to MongoDB ──────────────────────────────────────────────────────
require('./config/db')();

// ── Routes ──────────────────────────────────────────────────────────────────
app.get('/health', (req, res) => {
  const dbState = require('mongoose').connection.readyState;
  if (dbState === 1) {
    return res.status(200).json({ status: 'ok' });
  }
  // Don't reveal DB state details publicly
  res.status(503).json({ status: 'unavailable' });
});
app.get('/favicon.ico', (req, res) => res.sendFile(require('path').join(__dirname, 'public', 'favicon.png'), { maxAge: '7d' }));
app.use('/static', express.static(require('path').join(__dirname, 'public'), { maxAge: '7d' }));
app.get('/', async (req, res, next) => {
  try {
    const { collectStatus, renderStatusPage } = require('./utils/statusPage');
    res.set('Cache-Control', 'no-store');
    res.send(renderStatusPage(await collectStatus(io), req.query.r));
  } catch (err) { next(err); }
});
app.get('/api/config', (req, res) => {
  res.json({
    kMaxFieldLength: parseInt(process.env.MAX_FIELD_LENGTH) || 500,
    kMaxMessageLength: parseInt(process.env.CHAT_MAX_LENGTH) || 1000,
    // The same limit createRide enforces, so the app warns before posting.
    kMaxPriceRupees: parseInt(process.env.MAX_FARE) || 9999,
    kMinRideDistanceKm: parseFloat(process.env.MIN_RIDE_DISTANCE_KM) || 1.5,
    kMaxRoutePoints: parseInt(process.env.MAX_ROUTE_POINTS) || 500,
    kDefaultSearchRadiusM: parseFloat(process.env.SEARCH_RADIUS_DEFAULT_M) || 2000,
  });
});
app.use('/api/auth', authRoutes);
app.use('/api/rides', rideLimiter, rideRoutes);
app.use('/api/admin', adminRoutes);

app.use('/api', (req, res) => res.status(404).json({ error: 'Not found.' }));

// ── Global error handler ────────────────────────────────────────────────────
const CLIENT_ERRORS = { 400: 'Invalid request.', 403: 'Not allowed.', 413: 'That file is too large.' };
app.use((err, req, res, next) => {
  const status = err.status || err.statusCode || 500;
  if (status >= 500) logger.error('Unhandled error:', err);
  if (res.headersSent) return next(err);
  res.status(status).json({
    error: CLIENT_ERRORS[status] || (process.env.NODE_ENV === 'production' ? 'Internal server error' : err.message),
  });
});

// ── Graceful shutdown ───────────────────────────────────────────────────────
const shutdown = (signal) => {
  logger.info(`${signal} received. Shutting down gracefully.`);
  // Closes the sockets and then the HTTP server; open sockets alone would keep it alive.
  io.close(async () => {
    await require('mongoose').disconnect().catch(() => {});
    process.exit(0);
  });
  setTimeout(() => process.exit(1), 10000).unref();
};
process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));

process.on('unhandledRejection', (reason, promise) => {
  logger.error('⚠️  Unhandled Promise Rejection:', reason);
});

process.on('uncaughtException', (error) => {
  logger.error('💥 Uncaught Exception:', error);
  process.exit(1);
});

// ── Forgotten rides ─────────────────────────────────────────────────────────
// The free Render instance restarts often, so the first run comes early.
const FIRST_SWEEP_MS = 60 * 1000;
const SWEEP_INTERVAL_MS = 10 * 60 * 1000;
const runSweep = () => sweepRides(socketHelpers).catch((err) => logger.error('[RideSweeper] Failed:', err));

// ── Start ───────────────────────────────────────────────────────────────────
let localIp = 'localhost';
const networkInterfaces = os.networkInterfaces();
for (const name in networkInterfaces) {
  for (const iface of networkInterfaces[name]) {
    if (iface.family === 'IPv4' && !iface.internal) { localIp = iface.address; break; }
  }
  if (localIp !== 'localhost') break;
}
if (require.main === module) {
  server.listen(PORT, '0.0.0.0', () => {
    logger.info(`🚀 Server running on http://${localIp}:${PORT}`);
    setTimeout(runSweep, FIRST_SWEEP_MS);
    setInterval(runSweep, SWEEP_INTERVAL_MS);
  });
}

module.exports = { app, server };