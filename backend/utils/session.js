const crypto = require('crypto');
const User = require('../models/user');
const { HttpError } = require('./httpError');
const { signAccessToken, signRefreshToken, verifyAccessToken, verifyRefreshToken } = require('./jwt');

const MAX_SESSIONS = 10; // devices per account; the oldest is signed out first

const hashToken = (token) => crypto.createHash('sha256').update(String(token)).digest('hex');

/** Turn an access token into the current user, or throw an HttpError. */
async function authenticateToken(token) {
  let payload;
  try {
    payload = verifyAccessToken(token);
  } catch (err) {
    if (err.name === 'TokenExpiredError') throw new HttpError(401, 'Token expired. Please log in again.', 'TOKEN_EXPIRED');
    throw new HttpError(401, 'Invalid token.');
  }
  const user = await User.findById(payload.id, 'name email isBanned verificationStatus tokensValidFrom').lean();
  if (!user) throw new HttpError(401, 'User account has been deleted.', 'USER_DELETED');
  if (user.isBanned) throw new HttpError(403, 'Your account has been suspended. Contact support.', 'ACCOUNT_BANNED');
  if (user.tokensValidFrom && payload.iat * 1000 < user.tokensValidFrom.getTime()) {
    throw new HttpError(401, 'Session expired. Please log in again.');
  }
  return { id: user._id, email: user.email, name: user.name, verificationStatus: user.verificationStatus || 'none' };
}

/** Sign a new access + refresh token pair for a user. Only a hash of the refresh token is stored. */
async function issueSession(user) {
  const claims = { id: user._id, email: user.email };
  const accessToken = signAccessToken(claims);
  const refreshToken = signRefreshToken({ ...claims, jti: crypto.randomUUID() });
  await User.updateOne(
    { _id: user._id },
    { $push: { refreshTokens: { $each: [hashToken(refreshToken)], $slice: -MAX_SESSIONS } } },
  );
  return { accessToken, refreshToken };
}

/**
 * Exchange a refresh token for a new access token. Once a refresh token is
 * past half its life a new one comes with it, so people who keep using the app
 * stay signed in.
 */
async function refreshSession(token) {
  let payload;
  try {
    payload = verifyRefreshToken(token);
  } catch {
    throw new HttpError(401, 'Invalid or expired refresh token.');
  }
  const user = await User.findById(payload.id).select('+refreshTokens').lean();
  if (!user) throw new HttpError(404, 'User not found.');
  if (user.isBanned) throw new HttpError(403, 'Your account has been suspended.', 'ACCOUNT_BANNED');
  // Sessions from before tokens were hashed are stored as they are.
  if (!user.refreshTokens?.some((t) => t === hashToken(token) || t === token)) {
    throw new HttpError(401, 'Refresh token has been revoked.');
  }
  const halfLife = payload.iat + (payload.exp - payload.iat) / 2;
  if (Date.now() / 1000 > halfLife) return issueSession(user);
  return { accessToken: signAccessToken({ id: user._id, email: user.email }) };
}

async function endSession(userId, token) {
  await User.updateOne({ _id: userId }, { $pull: { refreshTokens: { $in: [hashToken(token), String(token)] } } });
}

/** Fields that sign an account out everywhere. JWT times are whole seconds. */
const revokeAllSessions = () => ({
  refreshTokens: [],
  tokensValidFrom: new Date(Math.floor(Date.now() / 1000) * 1000),
});

/** User id from a valid access token without a database lookup, for rate limiting. */
function userIdFromHeader(authorization) {
  if (!authorization?.startsWith('Bearer ')) return null;
  try {
    return verifyAccessToken(authorization.slice(7)).id || null;
  } catch {
    return null;
  }
}

module.exports = { authenticateToken, issueSession, refreshSession, endSession, revokeAllSessions, userIdFromHeader };
