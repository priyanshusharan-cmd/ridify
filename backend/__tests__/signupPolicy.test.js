// Controller regression tests independent of external services.
process.env.ADMIN_EMAILS = 'admin@example.com';
process.env.JWT_SECRET = 'unit-test';
process.env.JWT_REFRESH_SECRET = 'unit-refresh';
jest.mock('../utils/emailjs', () => ({ sendOtpEmail: jest.fn() }));
jest.mock('../utils/logger', () => ({ info: jest.fn(), error: jest.fn() }));
const Settings = require('../models/appSettings');
const User = require('../models/user');
const Otp = require('../models/OtpVerification');
const admin = require('../controllers/adminController');
const auth = require('../controllers/authController');
const adminOnly = require('../middleware/adminOnly');
const bcrypt = require('bcrypt');
const { sendOtpEmail } = require('../utils/emailjs');

let saved;
const original = process.env.ALLOWED_EMAIL_DOMAIN;
beforeEach(() => {
  process.env.ALLOWED_EMAIL_DOMAIN = 'BMSC.AC.IN';
  saved = null;
  jest.spyOn(Settings, 'findOne').mockImplementation(() => ({ lean: async () => saved }));
  jest.spyOn(Settings, 'findOneAndUpdate').mockImplementation(async (_, change) => {
    saved = { ...(saved || change.$setOnInsert), ...change.$set };
    return saved;
  });
});
afterEach(() => {
  if (original == null) delete process.env.ALLOWED_EMAIL_DOMAIN;
  else process.env.ALLOWED_EMAIL_DOMAIN = original;
  jest.restoreAllMocks();
  jest.clearAllMocks();
});
async function call(handler, body = {}, email = 'admin@example.com') {
  const res = { code: 200, status(n) { this.code = n; return this; }, json(data) { this.data = data; } };
  await handler({ body, user: { email } }, res);
  return res;
}
test('admin sees the environment default and can explicitly disable it', async () => {
  expect((await call(admin.getSignupDomains)).data).toEqual({ enabled: true, domains: ['bmsc.ac.in'] });
  await call(admin.updateSignupDomains, { enabled: false });
  expect((await call(admin.getSignupDomains)).data).toEqual({ enabled: false, domains: ['bmsc.ac.in'] });
  jest.spyOn(User, 'findOne').mockResolvedValue(null);
  jest.spyOn(Otp, 'findOne').mockResolvedValue(null);
  jest.spyOn(Otp, 'findOneAndUpdate').mockResolvedValue({});
  expect((await call(auth.requestSignupOtp, { email: 'new@yahoo.com' })).code).toBe(200);
  expect(sendOtpEmail).toHaveBeenCalledTimes(1);
});
test('first list edit preserves the active restriction, with exact, normalized domains', async () => {
  const edited = await call(admin.updateSignupDomains, { domains: ['@Gmail.com', 'x@gmail.com', 'bmsc.ac.in'] });
  expect(edited.data).toEqual({ enabled: true, domains: ['gmail.com', 'bmsc.ac.in'] });
  for (const email of ['a@evilgmail.com', 'a@cs.bmsc.ac.in', 'a@yahoo.com']) {
    expect((await call(auth.requestSignupOtp, { email })).code).toBe(403);
    const denied = await call(auth.register, { email, otp: '123456', name: 'Tester', password: 'password123' });
    expect(denied.code).toBe(403);
    expect(denied.data.code).toBe('DOMAIN_NOT_ALLOWED');
  }
  expect(sendOtpEmail).not.toHaveBeenCalled();
  jest.spyOn(User, 'findOne').mockResolvedValue(null);
  jest.spyOn(Otp, 'findOne').mockResolvedValue(null);
  jest.spyOn(Otp, 'findOneAndUpdate').mockResolvedValue({});
  for (const email of ['a@GMAIL.COM', 'a@bmsc.ac.in']) {
    expect((await call(auth.requestSignupOtp, { email })).code).toBe(200);
  }
});
test('a previous user outside the list can log in without reading domain settings', async () => {
  const email = 'old@yahoo.com';
  const password = 'password123';
  const user = { _id: '123', email, password: await bcrypt.hash(password, 4) };
  jest.spyOn(User, 'findOne').mockReturnValue({ select: async () => user });
  jest.spyOn(User, 'updateOne').mockResolvedValue({});
  const result = await call(auth.login, { email, password });
  expect(result.code).toBe(200);
  expect(result.data.accessToken).toBeTruthy();
  expect(Settings.findOne).not.toHaveBeenCalled();
});
test('invalid edits and non-admin access are rejected', async () => {
  expect((await call(adminOnly, {}, 'other@example.com')).code).toBe(403);
  for (const body of [{}, { enabled: 1 }, { domains: ['bad name'] }, { domains: Array(101).fill('a.com') }]) {
    expect((await call(admin.updateSignupDomains, body)).code).toBe(400);
  }
  expect(Settings.findOneAndUpdate).not.toHaveBeenCalled();
});
