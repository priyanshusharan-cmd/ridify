const crypto = require('crypto');

const OTP_TTL_MS = 10 * 60 * 1000;
const MAX_OTP_ATTEMPTS = 5;

function generateOtp() {
  return crypto.randomInt(100000, 1000000).toString();
}

/** Keyed, so a leaked database can't be searched for 6-digit codes. */
function hashOtp(otp) {
  return crypto.createHmac('sha256', process.env.JWT_SECRET).update(String(otp)).digest('hex');
}

module.exports = { OTP_TTL_MS, MAX_OTP_ATTEMPTS, generateOtp, hashOtp };
