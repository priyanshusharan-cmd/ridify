const express = require('express');
const adminOnly = require('../middleware/adminOnly');
const authenticate = require('../middleware/authenticate');
const { loginLimiter, otpLimiter } = require('../middleware/rateLimits');
const {
  requestSignupOtp, register, login, requestLoginOtp, deleteUser, deleteAllUsers, refreshToken, logout,
  changePassword, getProfile, updateProfile, uploadId,
} = require('../controllers/authController');

const router = express.Router();

router.post('/signup-otp-request', otpLimiter, requestSignupOtp);
router.post('/register', loginLimiter, register);
router.post('/login', loginLimiter, login);
router.post('/login-otp-request', otpLimiter, requestLoginOtp);
router.post('/refresh', refreshToken);
router.post('/logout', authenticate, logout);
router.patch('/change-password', authenticate, loginLimiter, changePassword);

router.delete('/users', authenticate, adminOnly, deleteAllUsers);
router.delete('/user/:email', authenticate, deleteUser);
router.patch('/user/:email', authenticate, updateProfile);
router.get('/user/:email/profile', authenticate, getProfile);
// server.js leaves this body unparsed: photos are larger than the normal limit,
// and only signed-in users may send something that big.
router.post('/user/:email/upload-id', authenticate, express.json({ limit: '8mb' }), uploadId);

module.exports = router;
