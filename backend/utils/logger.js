const winston = require('winston');

const isProduction = process.env.NODE_ENV === 'production';

// Winston drops extra string arguments (logger.error('Failed:', err.message)),
// so add them to the message. Objects are already merged by winston itself.
const appendExtras = winston.format((info) => {
  const extras = (info[Symbol.for('splat')] || [])
    .filter((e) => e !== undefined && (e === null || typeof e !== 'object' || Array.isArray(e)))
    .map((e) => (Array.isArray(e) ? JSON.stringify(e) : String(e)));
  if (extras.length) info.message = [info.message, ...extras].join(' ');
  return info;
});

// Never write credentials to the log, wherever they come from.
const SECRETS = [
  [/Bearer\s+\S+/gi, 'Bearer [REDACTED]'],
  [/\beyJ[\w-]+\.[\w-]+\.[\w-]+/g, '[REDACTED JWT]'],
  [/(mongodb(?:\+srv)?:\/\/)[^@\s]+@/gi, '$1[REDACTED]@'],
];
const redact = winston.format((info) => {
  for (const key of ['message', 'stack']) {
    if (typeof info[key] !== 'string') continue;
    for (const [pattern, replacement] of SECRETS) info[key] = info[key].replace(pattern, replacement);
  }
  return info;
});

module.exports = winston.createLogger({
  level: process.env.LOG_LEVEL || (isProduction ? 'warn' : 'debug'),
  format: winston.format.combine(
    winston.format.timestamp(),
    winston.format.errors({ stack: true }),
    appendExtras(),
    redact(),
    ...(isProduction
      ? [winston.format.json()]
      : [winston.format.colorize({ all: true }), winston.format.simple()]),
  ),
  transports: [new winston.transports.Console()],
  defaultMeta: { service: 'ridify-backend' },
});
