// ALLOWED_ORIGIN is a comma-separated list shared by the HTTP API and Socket.IO.
const allowedOrigins = (process.env.ALLOWED_ORIGIN || '').split(',').map((s) => s.trim()).filter(Boolean);

function isOriginAllowed(origin) {
  // Mobile apps, health checks and curl send no Origin; CORS doesn't apply to them.
  if (!origin) return true;
  if (allowedOrigins.includes(origin)) return true;
  if (process.env.NODE_ENV === 'production') return false;
  return allowedOrigins.length === 0 || allowedOrigins.includes('*');
}

/** `origin` callback for the cors package and Socket.IO. */
function corsOrigin(origin, callback) {
  if (isOriginAllowed(origin)) return callback(null, true);
  const err = new Error(`CORS: Origin '${origin}' not allowed`);
  err.status = 403;
  callback(err);
}

module.exports = { corsOrigin, isOriginAllowed };
