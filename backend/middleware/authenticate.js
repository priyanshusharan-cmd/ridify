const logger = require('../utils/logger');
const { HttpError } = require('../utils/httpError');
const { authenticateToken } = require('../utils/session');

module.exports = async function authenticate(req, res, next) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Authentication required. Provide a Bearer token.' });
  }
  try {
    req.user = await authenticateToken(authHeader.slice(7));
  } catch (err) {
    if (err instanceof HttpError) {
      return res.status(err.status).json({ error: err.message, ...(err.code && { code: err.code }) });
    }
    // A database hiccup must not look like a bad token, or the app signs people out.
    logger.error('Authentication lookup failed:', err);
    return res.status(503).json({ error: 'Service is busy. Please try again.' });
  }
  next();
};
