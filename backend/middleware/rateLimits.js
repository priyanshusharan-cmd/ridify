const { rateLimit, ipKeyGenerator } = require('express-rate-limit');
const { userIdFromHeader } = require('../utils/session');

const MINUTE = 60 * 1000;
const byIp = (req) => ipKeyGenerator(req.ip || '');
// Students on campus Wi-Fi share one IP address, so signed-in people are
// counted per account and never use up each other's allowance.
const byUser = (req) => {
  const id = userIdFromHeader(req.headers.authorization);
  return id ? `user:${id}` : byIp(req);
};

const limiter = (options) => rateLimit({
  standardHeaders: true,
  legacyHeaders: false,
  validate: { xForwardedForHeader: false },
  ...options,
  message: { error: options.message },
});

/** Everything. */
const globalLimiter = limiter({
  windowMs: MINUTE,
  limit: (req) => (userIdFromHeader(req.headers.authorization) ? 200 : 400),
  keyGenerator: byUser,
  message: 'Too many requests, please slow down.',
});

/** Ride actions and searches. */
const rideLimiter = limiter({
  windowMs: MINUTE,
  limit: 150,
  keyGenerator: byUser,
  message: 'Too many ride actions. Please slow down.',
});

/** Wrong passwords and codes, per account and network. Successful logins don't count. */
const loginLimiter = limiter({
  windowMs: 15 * MINUTE,
  limit: 15,
  skipSuccessfulRequests: true,
  keyGenerator: (req) => `${byIp(req)}_${String(req.user?.email || req.body?.email || '').trim().toLowerCase()}`,
  message: 'Too many attempts. Please wait 15 minutes.',
});

/** Emails we send. High enough for a whole class signing up on the same Wi-Fi. */
const otpLimiter = limiter({
  windowMs: 15 * MINUTE,
  limit: parseInt(process.env.OTP_RATE_LIMIT_MAX) || 100,
  keyGenerator: byIp,
  message: 'Too many codes requested. Please wait 15 minutes.',
});

module.exports = { globalLimiter, rideLimiter, loginLimiter, otpLimiter };
