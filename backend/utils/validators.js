const mongoose = require('mongoose');

const MAX_FIELD_LENGTH = parseInt(process.env.MAX_FIELD_LENGTH) || 500;

/**
 * Validate email format: must have local part, @, and a TLD (e.g. .com)
 */
function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[a-zA-Z]{2,}$/.test(String(email).trim());
}

/**
 * Validate that a string is a valid MongoDB ObjectId.
 */
function isValidObjectId(id) {
  return typeof id === 'string' && mongoose.Types.ObjectId.isValid(id);
}

/** Single-line text: no control characters, no repeated whitespace. */
function cleanText(value, maxLength = MAX_FIELD_LENGTH) {
  if (typeof value !== 'string') return '';
  // eslint-disable-next-line no-control-regex
  return value.replace(/[\u0000-\u001f\u007f]/g, ' ').replace(/ {2,}/g, ' ').trim().slice(0, maxLength);
}

/** Age arrives as a string or number; returns it as a string, or null if invalid. */
function parseAge(value) {
  const age = String(value).trim();
  return /^\d{1,3}$/.test(age) && Number(age) >= 1 && Number(age) <= 120 ? age : null;
}

module.exports = { MAX_FIELD_LENGTH, isValidEmail, isValidObjectId, cleanText, parseAge };
