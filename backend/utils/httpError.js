const logger = require('./logger');

/** An expected failure with a status code and a message that is safe to show users. */
class HttpError extends Error {
  constructor(status, message, code) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

/**
 * Wrap a controller. HttpErrors reach the client as they are; anything else is
 * logged in full on the server and hidden behind a generic message.
 */
const handle = (name, fn) => async (req, res, next) => {
  try {
    await fn(req, res, next);
  } catch (err) {
    if (res.headersSent) return next(err);
    if (err instanceof HttpError) {
      return res.status(err.status).json({ error: err.message, ...(err.code && { code: err.code }) });
    }
    logger.error(`${name} failed:`, err);
    res.status(500).json({ error: 'Something went wrong. Please try again.' });
  }
};

module.exports = { HttpError, handle };
