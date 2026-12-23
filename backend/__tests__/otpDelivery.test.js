process.env.JWT_SECRET = 'test-secret';
jest.mock('../utils/logger', () => ({ error: jest.fn() }));
const { sendOtpEmail } = require('../utils/emailjs');
const { requestSignupOtp, requestLoginOtp } = require('../controllers/authController');
const User = require('../models/user');
const Settings = require('../models/appSettings');
const Otp = require('../models/OtpVerification');
const logger = require('../utils/logger');

beforeEach(() => {
  jest.replaceProperty(process, 'env', { ...process.env,
    EMAILJS_SERVICE_ID: 'test', EMAILJS_TEMPLATE_ID: 'test',
    EMAILJS_PUBLIC_KEY: 'public', EMAILJS_PRIVATE_KEY: 'private' });
  jest.spyOn(global, 'fetch').mockResolvedValue({
    ok: false, status: 412, text: async () => 'Gmail_API: Invalid grant. private details'
  });
});
afterEach(() => {
  jest.restoreAllMocks();
  jest.clearAllMocks();
});

test('missing credentials fail before a network request', async () => {
  delete process.env.EMAILJS_PRIVATE_KEY;
  await expect(sendOtpEmail('a@example.com', '123456')).rejects.toMatchObject({ code: 'OTP_DELIVERY_UNAVAILABLE' });
  expect(fetch).not.toHaveBeenCalled();
});

test.each([requestSignupOtp, requestLoginOtp])('%p leaves no code or cooldown after a rejected send', async handler => {
  const email = 'a@example.com';
  const user = { email, save: jest.fn() };
  jest.spyOn(Settings, 'findOne').mockReturnValue({ lean: async () => ({}) });
  jest.spyOn(User, 'findOne').mockReturnValue(handler === requestSignupOtp ? null : { select: async () => user });
  jest.spyOn(Otp, 'findOne').mockResolvedValue(null);
  jest.spyOn(Otp, 'findOneAndUpdate').mockResolvedValue({});
  const res = { status: jest.fn().mockReturnThis(), json: jest.fn() };
  await handler({ body: { email } }, res);
  expect(res.status).toHaveBeenCalledWith(503);
  expect(res.json).toHaveBeenCalledWith(expect.objectContaining({ code: 'OTP_DELIVERY_UNAVAILABLE' }));
  expect(logger.error).toHaveBeenCalledWith('Reconnect the Gmail sender in EmailJS.');
  expect(JSON.stringify(res.json.mock.calls)).not.toMatch(/gmail|private/i);
  expect(user.save).not.toHaveBeenCalled();
  expect(Otp.findOneAndUpdate).not.toHaveBeenCalled();
});

test('accepted delivery returns success', async () => {
  fetch.mockResolvedValueOnce({ ok: true });
  await expect(sendOtpEmail('a@example.com', '123456')).resolves.toBe(true);
});
