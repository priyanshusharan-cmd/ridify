/**
 * Admin sign-up domain allow-list: gates NEW sign-ups only.
 * - toggle off, or toggle on with an empty list → every domain may sign up
 * - toggle on with domains → only those domains may sign up
 * - existing accounts from other domains keep logging in
 */
process.env.JWT_SECRET = 'test-secret';
process.env.JWT_REFRESH_SECRET = 'test-refresh-secret';
process.env.ADMIN_EMAILS = 'admin@gmail.com';
process.env.BCRYPT_ROUNDS = '4';
delete process.env.ALLOWED_EMAIL_DOMAIN;

jest.mock('../utils/emailjs', () => ({ sendOtpEmail: jest.fn(async () => {}) }));
jest.mock('../utils/logger', () => ({ info: () => {}, error: () => {}, warn: () => {}, debug: () => {} }));

const express = require('express');
const request = require('supertest');
const mongoose = require('mongoose');
const bcrypt = require('bcrypt');
const { MongoMemoryServer } = require('mongodb-memory-server');
const { normalizeDomain, isEmailAllowedBy } = require('../utils/signupDomains');

let mongo, app, adminToken;
const User = require('../models/user');
const OtpVerification = require('../models/OtpVerification');

beforeAll(async () => {
  mongo = await MongoMemoryServer.create();
  // Supply Node OS directly because Jest runs CommonJS without VM module imports.
  await mongoose.connect(mongo.getUri(), { runtimeAdapters: { os: require('node:os') } });
  app = express();
  app.use(express.json());
  app.use('/api/auth', require('../routes/auth'));
  app.use('/api/admin', require('../routes/admin'));

  await User.create({ name: 'Admin', email: 'admin@gmail.com', password: await bcrypt.hash('password123', 4), isVerified: true });
  await User.create({ name: 'Old', email: 'old@yahoo.com', password: await bcrypt.hash('password123', 4), isVerified: true });
  const res = await request(app).post('/api/auth/login').send({ email: 'admin@gmail.com', password: 'password123' });
  adminToken = res.body.accessToken;
}, 120000); // First run may need to download the test database binary.

afterAll(async () => {
  await mongoose.disconnect();
  await mongo?.stop();
});

beforeEach(async () => {
  await OtpVerification.deleteMany({});
});

const setDomains = (body) => request(app)
  .patch('/api/admin/settings/signup-domains')
  .set('Authorization', `Bearer ${adminToken}`)
  .send(body);
const askOtp = (email) => request(app).post('/api/auth/signup-otp-request').send({ email });

describe('helpers', () => {
  test('normalizeDomain accepts bare domains, @domain and full emails', () => {
    expect(normalizeDomain('BMSC.ac.in')).toBe('bmsc.ac.in');
    expect(normalizeDomain('@gmail.com')).toBe('gmail.com');
    expect(normalizeDomain('priyanshu.cs24@bmsc.ac.in')).toBe('bmsc.ac.in');
    expect(normalizeDomain('not a domain')).toBeNull();
    expect(normalizeDomain('localhost')).toBeNull();
  });

  test('isEmailAllowedBy matches exact domains only', () => {
    const policy = { enabled: true, domains: ['bmsc.ac.in'] };
    expect(isEmailAllowedBy(policy, 'a@bmsc.ac.in')).toBe(true);
    expect(isEmailAllowedBy(policy, 'a@evilbmsc.ac.in')).toBe(false);
    expect(isEmailAllowedBy(policy, 'a@gmail.com')).toBe(false);
    expect(isEmailAllowedBy({ enabled: true, domains: [] }, 'a@gmail.com')).toBe(true);
    expect(isEmailAllowedBy({ enabled: false, domains: ['bmsc.ac.in'] }, 'a@gmail.com')).toBe(true);
  });
});

describe('admin endpoints', () => {
  test('non-admins cannot read or change the list', async () => {
    const login = await request(app).post('/api/auth/login').send({ email: 'old@yahoo.com', password: 'password123' });
    const res = await request(app).get('/api/admin/settings/signup-domains').set('Authorization', `Bearer ${login.body.accessToken}`);
    expect(res.status).toBe(403);
  });

  test('defaults to off with an empty list', async () => {
    const res = await request(app).get('/api/admin/settings/signup-domains').set('Authorization', `Bearer ${adminToken}`);
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ enabled: false, domains: [] });
  });

  test('normalizes, de-duplicates and rejects invalid domains', async () => {
    let res = await setDomains({ domains: ['@BMSC.ac.in', 'x@bmsc.ac.in', 'gmail.com'] });
    expect(res.status).toBe(200);
    expect(res.body.domains).toEqual(['bmsc.ac.in', 'gmail.com']);
    res = await setDomains({ domains: ['bad domain'] });
    expect(res.status).toBe(400);
    res = await setDomains({ enabled: 'yes' });
    expect(res.status).toBe(400);
  });
});

describe('sign-up enforcement', () => {
  test('toggle off → any domain can sign up', async () => {
    await setDomains({ enabled: false, domains: ['bmsc.ac.in'] });
    expect((await askOtp('new1@hotmail.com')).status).toBe(200);
  });

  test('toggle on with empty list → any domain can sign up', async () => {
    await setDomains({ enabled: true, domains: [] });
    expect((await askOtp('new2@hotmail.com')).status).toBe(200);
  });

  test('toggle on with domains → only listed domains can sign up (OTP and register)', async () => {
    await setDomains({ enabled: true, domains: ['bmsc.ac.in'] });
    const blocked = await askOtp('new3@gmail.com');
    expect(blocked.status).toBe(403);
    expect(blocked.body.code).toBe('DOMAIN_NOT_ALLOWED');
    expect(blocked.body.error).toContain('@bmsc.ac.in');

    // register is gated too, even if an OTP was obtained earlier
    await OtpVerification.create({ email: 'new4@gmail.com', otp: '123456' });
    const reg = await request(app).post('/api/auth/register')
      .send({ name: 'N', email: 'new4@gmail.com', password: 'password123', otp: '123456' });
    expect(reg.status).toBe(403);

    expect((await askOtp('priyanshu.cs24@bmsc.ac.in')).status).toBe(200);
  });

  test('existing accounts from other domains still log in', async () => {
    await setDomains({ enabled: true, domains: ['bmsc.ac.in'] });
    const res = await request(app).post('/api/auth/login').send({ email: 'old@yahoo.com', password: 'password123' });
    expect(res.status).toBe(200);
    expect(res.body.accessToken).toBeTruthy();
  });
});
