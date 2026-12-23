const bcrypt = require('bcrypt');
const logger = require('../utils/logger');
const User = require('../models/user');
const Ride = require('../models/ride');
const OtpVerification = require('../models/OtpVerification');
const { isValidEmail, cleanText, parseAge, MAX_FIELD_LENGTH } = require('../utils/validators');
const { HttpError, handle } = require('../utils/httpError');
const { issueSession, refreshSession, endSession, revokeAllSessions } = require('../utils/session');
const { removeUserFromAllRides, updateUserInRides } = require('../utils/accountCleanup');
const { sendOtpEmail } = require('../utils/emailjs');
const { OTP_TTL_MS, MAX_OTP_ATTEMPTS, generateOtp, hashOtp } = require('../utils/otpGenerator');
const { getSignupDomainPolicy, isEmailAllowedBy, domainRejectionMessage } = require('../utils/signupDomains');

const BCRYPT_ROUNDS = parseInt(process.env.BCRYPT_ROUNDS) || 12;
const ADMIN_EMAILS = (process.env.ADMIN_EMAILS || '').split(',').map(e => e.trim().toLowerCase()).filter(Boolean);
const ID_UPLOAD_TIMEOUT_MS = 45 * 1000;

const normalizeEmail = (value) => (typeof value === 'string' ? value.trim().toLowerCase() : '');

const publicUser = (user) => ({
  id: user._id,
  name: user.name,
  age: user.age,
  email: user.email,
  isAdmin: ADMIN_EMAILS.includes(user.email),
  verificationStatus: user.verificationStatus || 'none',
});

/** People may only act on their own account. */
const requireSelf = (req, message) => {
  if (req.user.email !== normalizeEmail(req.params.email)) throw new HttpError(403, message);
};

const requireCooldownOver = (lastSentAt) => {
  const waitMs = lastSentAt ? OTP_TTL_MS - (Date.now() - lastSentAt.getTime()) : 0;
  if (waitMs > 0) {
    throw new HttpError(429, `Please wait ${Math.ceil(waitMs / 60000)} minute(s) before requesting another OTP.`);
  }
};

async function deliverOtp(email, otp) {
  try {
    await sendOtpEmail(email, otp);
  } catch (err) {
    if (err.code !== 'OTP_DELIVERY_UNAVAILABLE') throw err;
    logger.error(err.message);
    throw new HttpError(
      503,
      'We couldn’t send your code. Email delivery is temporarily unavailable. Please try again later.',
      err.code,
    );
  }
}

/** Admin-managed sign-up domain allow-list (new accounts only). */
async function requireAllowedDomain(email) {
  const policy = await getSignupDomainPolicy();
  if (!isEmailAllowedBy(policy, email)) throw new HttpError(403, domainRejectionMessage(policy), 'DOMAIN_NOT_ALLOWED');
}

// ── Request Signup OTP ──────────────────────────────────────────────────────
const requestSignupOtp = handle('requestSignupOtp', async (req, res) => {
  const email = normalizeEmail(req.body.email);
  if (!email) throw new HttpError(400, 'Email is required.');
  if (!isValidEmail(email) || email.length > MAX_FIELD_LENGTH) throw new HttpError(400, 'Invalid email format.');

  await requireAllowedDomain(email);
  if (await User.findOne({ email })) throw new HttpError(409, 'Email already registered. Please log in.');
  requireCooldownOver((await OtpVerification.findOne({ email }))?.lastOtpSentAt);

  // Send first: a failed email must leave no code and no cooldown behind.
  const otp = generateOtp();
  await deliverOtp(email, otp);
  const now = new Date();
  await OtpVerification.findOneAndUpdate(
    { email },
    { $set: { otp: hashOtp(otp), attempts: 0, lastOtpSentAt: now, createdAt: now } },
    { upsert: true },
  );
  res.json({ message: 'Signup OTP sent to your email.' });
});

/** Every guess is counted before it is checked, so parallel guesses can't slip through. */
async function checkSignupOtp(email, otp) {
  const record = await OtpVerification.findOneAndUpdate(
    { email, attempts: { $not: { $gte: MAX_OTP_ATTEMPTS } } },
    { $inc: { attempts: 1 } },
    { returnDocument: 'after' },
  );
  if (!record) {
    if (await OtpVerification.exists({ email })) {
      throw new HttpError(429, 'Too many wrong attempts. Please request a new OTP.');
    }
    throw new HttpError(400, 'No OTP requested for this email. Please request an OTP first.');
  }
  if (Date.now() - record.lastOtpSentAt.getTime() > OTP_TTL_MS) {
    throw new HttpError(400, 'OTP has expired. Please request a new one.');
  }
  if (record.otp !== hashOtp(otp)) {
    throw new HttpError(400, `Invalid OTP. ${MAX_OTP_ATTEMPTS - record.attempts} attempt(s) remaining.`);
  }
}

// ── Register ────────────────────────────────────────────────────────────────
const register = handle('register', async (req, res) => {
  const { password } = req.body;
  const name = cleanText(req.body.name);
  const email = normalizeEmail(req.body.email);
  const otp = String(req.body.otp ?? '').trim();
  if (!name || !email || typeof password !== 'string' || !password || !otp) {
    throw new HttpError(400, 'Name, email, password, and OTP are required.');
  }
  if (password.length < 8) throw new HttpError(400, 'Password must be at least 8 characters.');
  if (email.length > MAX_FIELD_LENGTH || password.length > 200) {
    throw new HttpError(400, 'One or more fields exceed maximum length.');
  }
  const age = req.body.age ? parseAge(req.body.age) : undefined;
  if (age === null) throw new HttpError(400, 'Invalid age.');
  if (!isValidEmail(email)) throw new HttpError(400, 'Invalid email format.');

  await requireAllowedDomain(email);
  if (await User.findOne({ email })) throw new HttpError(409, 'Email already registered. Please log in.');
  await checkSignupOtp(email, otp);

  let user;
  try {
    user = await User.create({
      name,
      age,
      email,
      password: await bcrypt.hash(password, BCRYPT_ROUNDS),
      isVerified: true, // The OTP proved they own this address.
    });
  } catch (err) {
    if (err.code === 11000) throw new HttpError(409, 'Email already registered. Please log in.');
    throw err;
  }
  await OtpVerification.deleteOne({ email }); // Clear the used OTP

  res.status(201).json({ message: 'Registration successful.', user: publicUser(user), ...await issueSession(user) });
});

/** Same counting as sign-up; a correct code is cleared in one step so it works only once. */
async function checkLoginOtp(user, otp) {
  const counted = await User.findOneAndUpdate(
    { _id: user._id, otp: { $type: 'string' }, otpAttempts: { $not: { $gte: MAX_OTP_ATTEMPTS } } },
    { $inc: { otpAttempts: 1 } },
    { returnDocument: 'after' },
  ).select('+otp +otpExpiry +otpAttempts');
  const clear = { $unset: { otp: 1, otpExpiry: 1 }, $set: { otpAttempts: 0 } };
  if (!counted) {
    const { modifiedCount } = await User.updateOne({ _id: user._id, otpAttempts: { $gte: MAX_OTP_ATTEMPTS } }, clear);
    if (modifiedCount) throw new HttpError(429, 'Too many wrong attempts. Please request a new OTP.');
    throw new HttpError(401, 'Invalid OTP. Please request a new one.');
  }
  if (counted.otpExpiry < new Date()) {
    await User.updateOne({ _id: user._id }, clear);
    throw new HttpError(401, 'OTP has expired. Please request a new one.');
  }
  const hash = hashOtp(otp);
  if (counted.otp !== hash) {
    throw new HttpError(401, `Invalid OTP. ${MAX_OTP_ATTEMPTS - counted.otpAttempts} attempt(s) remaining.`);
  }
  const { modifiedCount } = await User.updateOne({ _id: user._id, otp: hash }, clear);
  if (!modifiedCount) throw new HttpError(401, 'Invalid OTP. Please request a new one.');
}

// ── Login ───────────────────────────────────────────────────────────────────
const login = handle('login', async (req, res) => {
  const email = normalizeEmail(req.body.email);
  const password = req.body.password ? String(req.body.password) : '';
  const otp = req.body.otp ? String(req.body.otp).trim() : '';
  if (!email) throw new HttpError(400, 'Email is required.');
  if (!password && !otp) throw new HttpError(400, 'Password or OTP is required.');
  if (email.length > MAX_FIELD_LENGTH || password.length > 200) throw new HttpError(400, 'Invalid credentials.');

  const user = await User.findOne({ email }).select('+password');
  if (!user) throw new HttpError(404, 'User not registered. Please sign up first.');

  if (otp) await checkLoginOtp(user, otp);
  else if (!await bcrypt.compare(password, user.password)) throw new HttpError(401, 'Invalid email or password.');

  // Only after the credentials are right: strangers don't get to see who is suspended.
  if (user.isBanned) throw new HttpError(403, 'Your account has been suspended. Contact support.', 'ACCOUNT_BANNED');

  res.json({ user: publicUser(user), ...await issueSession(user) });
});

// ── Request Login OTP ───────────────────────────────────────────────────────
const requestLoginOtp = handle('requestLoginOtp', async (req, res) => {
  const email = normalizeEmail(req.body.email);
  if (!email) throw new HttpError(400, 'Email is required.');

  const user = await User.findOne({ email }).select('+lastOtpSentAt');
  if (!user) throw new HttpError(404, 'User not registered. Please sign up first.');
  requireCooldownOver(user.lastOtpSentAt);

  // Send first: a failed email must leave no code and no cooldown behind.
  const otp = generateOtp();
  await deliverOtp(user.email, otp);
  user.otp = hashOtp(otp);
  user.otpExpiry = new Date(Date.now() + OTP_TTL_MS);
  user.otpAttempts = 0;
  user.lastOtpSentAt = new Date();
  await user.save();

  res.json({ message: 'If that email is registered, an OTP has been sent.' });
});

// ── Delete User ─────────────────────────────────────────────────────────────
// Only the user themselves or an admin can delete.
const deleteUser = handle('deleteUser', async (req, res) => {
  const email = normalizeEmail(req.params.email);
  const isSelf = req.user.email === email;
  if (!isSelf && !ADMIN_EMAILS.includes(req.user.email)) {
    throw new HttpError(403, 'You can only delete your own account.');
  }
  // Leaving mid-trip would strand the others in the car.
  if (isSelf && await Ride.exists({ status: 'started', $or: [{ riderEmail: email }, { boardedPassengers: email }] })) {
    throw new HttpError(409, 'Finish your current ride before deleting your account.');
  }
  const user = await User.findOneAndDelete({ email });
  if (!user) throw new HttpError(404, 'User not found.');
  await removeUserFromAllRides(req, email);
  res.json({ message: `User ${email} deleted.` });
});

// ── Delete All Users (admin only) ───────────────────────────────────────────
const deleteAllUsers = handle('deleteAllUsers', async (req, res) => {
  const adminEmail = req.user.email;
  logger.warn(`Admin ${adminEmail} triggered deleteAllUsers`);

  // Delete all users EXCEPT the admin who is triggering the wipe
  await User.deleteMany({ email: { $ne: adminEmail } });
  await Ride.deleteMany({});
  req.io.emit('database_wiped', { success: true, excludedEmail: adminEmail });
  res.json({ message: 'All other users and their rides deleted.' });
});

// ── Sessions ────────────────────────────────────────────────────────────────
const refreshToken = handle('refreshToken', async (req, res) => {
  const { refreshToken: token } = req.body;
  if (!token || typeof token !== 'string') throw new HttpError(400, 'Refresh token required.');
  res.json(await refreshSession(token));
});

const logout = handle('logout', async (req, res) => {
  const { refreshToken: token } = req.body;
  if (token) await endSession(req.user.id, token);
  res.json({ message: 'Logged out.' });
});

// ── Change Password ─────────────────────────────────────────────────────────
const changePassword = handle('changePassword', async (req, res) => {
  const { currentPassword, newPassword } = req.body;
  if (typeof currentPassword !== 'string' || typeof newPassword !== 'string' || !currentPassword || !newPassword) {
    throw new HttpError(400, 'Current and new passwords are required.');
  }
  if (currentPassword === newPassword) throw new HttpError(400, 'New password must be different.');
  if (newPassword.length < 8) throw new HttpError(400, 'New password must be at least 8 characters.');
  if (newPassword.length > 200) throw new HttpError(400, 'New password is too long.');

  const user = await User.findById(req.user.id).select('+password');
  if (!user) throw new HttpError(404, 'User not found.');
  if (!await bcrypt.compare(currentPassword, user.password)) throw new HttpError(401, 'Incorrect current password.');

  user.set({ password: await bcrypt.hash(newPassword, BCRYPT_ROUNDS), ...revokeAllSessions() });
  await user.save();
  // This device stays signed in with a new session; all others are closed.
  const session = await issueSession(user);
  req.disconnectUser(user.email);
  res.json({ message: 'Password updated successfully. All other sessions have been signed out.', ...session });
});

// ── Profile ─────────────────────────────────────────────────────────────────
const getProfile = handle('getProfile', async (req, res) => {
  requireSelf(req, 'Forbidden.');
  const user = await User.findById(req.user.id, 'name age verificationStatus idUrl').lean();
  if (!user) throw new HttpError(404, 'User not found.');
  res.json({ name: user.name, age: user.age || '', verificationStatus: user.verificationStatus || 'none', idUrl: user.idUrl || '' });
});

const updateProfile = handle('updateProfile', async (req, res) => {
  requireSelf(req, 'You can only edit your own profile.');
  const fields = {};
  if (req.body.name !== undefined) {
    fields.name = cleanText(req.body.name, 201);
    if (!fields.name || fields.name.length > 200) throw new HttpError(400, 'Invalid name.');
  }
  if (req.body.age !== undefined) {
    fields.age = parseAge(req.body.age);
    if (!fields.age) throw new HttpError(400, 'Invalid age.');
  }
  const user = await User.findByIdAndUpdate(req.user.id, { $set: fields }, { returnDocument: 'after' });
  if (!user) throw new HttpError(404, 'User not found.');
  if (fields.name) await updateUserInRides(user.email, { name: user.name });
  res.json({ user: { id: user._id, name: user.name, age: user.age, email: user.email } });
});

// ── ID verification ─────────────────────────────────────────────────────────
/** Only real photos: check the bytes, not the name the client gave the file. */
function isImage(base64) {
  if (typeof base64 !== 'string' || !/^[A-Za-z0-9+/]+={0,2}$/.test(base64)) return false;
  const head = Buffer.from(base64.slice(0, 32), 'base64');
  const ascii = head.toString('latin1');
  return head.subarray(0, 3).equals(Buffer.from([0xff, 0xd8, 0xff])) || // JPEG
    ascii.startsWith('\x89PNG') ||
    (ascii.startsWith('RIFF') && ascii.slice(8, 12) === 'WEBP') ||
    ascii.slice(4, 8) === 'ftyp'; // HEIC / HEIF
}

async function storeIdImage(email, base64) {
  let data;
  try {
    const response = await fetch(process.env.GOOGLE_APPS_SCRIPT_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ filename: email, base64 }),
      signal: AbortSignal.timeout(ID_UPLOAD_TIMEOUT_MS),
    });
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    data = await response.json();
  } catch (err) {
    logger.error('ID upload failed:', err.message);
    throw new HttpError(502, 'Could not upload your ID right now. Please try again.');
  }
  if (data.status !== 'success' || !/^https:\/\//.test(data.url)) {
    logger.error('ID storage refused the upload.');
    throw new HttpError(502, 'Could not upload your ID right now. Please try again.');
  }
  return data.url;
}

const uploadId = handle('uploadId', async (req, res) => {
  requireSelf(req, 'You can only upload ID for your own profile.');
  const { base64 } = req.body;
  if (!base64) throw new HttpError(400, 'Base64 image data is required.');
  if (!isImage(base64)) throw new HttpError(400, 'Please upload a photo (JPEG, PNG, WebP or HEIC).');
  if (!process.env.GOOGLE_APPS_SCRIPT_URL) {
    logger.error('GOOGLE_APPS_SCRIPT_URL is not set.');
    throw new HttpError(503, 'ID verification is not available right now.');
  }

  // Claim "pending" first so it persists if the user closes the app while
  // uploading. Verified people and IDs already in review stay as they are.
  const claimed = await User.findOneAndUpdate(
    { _id: req.user.id, $or: [{ verificationStatus: { $nin: ['verified', 'pending'] } }, { verificationStatus: 'pending', idUrl: { $in: [null, ''] } }] },
    { $set: { verificationStatus: 'pending' } },
  );
  if (!claimed) throw new HttpError(409, 'Your ID is already verified or under review.');

  let idUrl;
  try {
    idUrl = await storeIdImage(req.user.email, base64);
  } catch (err) {
    await User.updateOne({ _id: req.user.id, idUrl: { $in: [null, ''] } }, { $set: { verificationStatus: 'none' } });
    throw err;
  }
  await User.updateOne({ _id: req.user.id }, { $set: { idUrl, verificationStatus: 'pending' } });
  res.json({ message: 'ID uploaded successfully. Waiting for admin approval.', verificationStatus: 'pending' });
});

module.exports = {
  requestSignupOtp, register, login, requestLoginOtp, deleteUser, deleteAllUsers, refreshToken, logout,
  changePassword, getProfile, updateProfile, uploadId,
};
