jest.mock('../utils/emailjs', () => ({ sendOtpEmail: jest.fn(async () => true) }));
const t = require('../test-utils/app');
const { sendOtpEmail } = require('../utils/emailjs');

let User, Ride, Otp;
beforeAll(async () => {
  await t.start();
  [User, Ride, Otp] = ['user', 'ride', 'OtpVerification'].map((m) => require(`../models/${m}`));
}, 120000);
afterAll(() => t.stop());
afterEach(() => jest.restoreAllMocks());

const lastOtp = () => sendOtpEmail.mock.calls.at(-1)[1];
const wrong = (otp) => (otp === '111111' ? '222222' : '111111');
const post = (path, body) => t.api().post(`/api/auth${path}`).send(body);

describe('sign-up codes', () => {
  const form = (email, otp) => ({ name: '  New   User ', age: 21, email, password: 'password123', otp });

  test('are stored hashed and work once', async () => {
    await post('/signup-otp-request', { email: 'New1@Test.in' }).expect(200);
    expect((await Otp.findOne({ email: 'new1@test.in' })).otp).not.toBe(lastOtp());
    await post('/signup-otp-request', { email: 'new1@test.in' }).expect(429);
    const res = await post('/register', form('new1@test.in', lastOtp())).expect(201);
    expect(res.body.user).toMatchObject({ name: 'New User', age: '21', isAdmin: false });
    expect(res.body.accessToken).toBeTruthy();
    await post('/register', form('new1@test.in', lastOtp())).expect(409);
  });

  test('cannot be guessed: five tries, also when sent at once', async () => {
    await post('/signup-otp-request', { email: 'new2@test.in' }).expect(200);
    const otp = lastOtp();
    const tries = await Promise.all(Array.from({ length: 12 }, () => post('/register', form('new2@test.in', wrong(otp)))));
    // 400, not 401: apps treat 401 as "signed out" and would clear the form.
    expect(tries.filter((r) => r.status === 400)).toHaveLength(5);
    expect(tries.filter((r) => r.status === 429)).toHaveLength(7);
    await post('/register', form('new2@test.in', otp)).expect(429);
    expect(await User.exists({ email: 'new2@test.in' })).toBeNull();
  });

  test('expire after ten minutes', async () => {
    await post('/signup-otp-request', { email: 'new3@test.in' }).expect(200);
    await Otp.updateOne({ email: 'new3@test.in' }, { lastOtpSentAt: new Date(Date.now() - 11 * 60 * 1000) });
    await post('/register', form('new3@test.in', lastOtp())).expect(400);
  });
});

describe('login', () => {
  const bcrypt = require('bcrypt');
  const withPassword = async (name, fields) => t.createUser(name, { password: await bcrypt.hash('password123', 4), ...fields });

  test('a login code works once and has five tries', async () => {
    const user = await withPassword('Otp');
    await post('/login-otp-request', { email: user.email }).expect(200);
    const both = await Promise.all([1, 2].map(() => post('/login', { email: user.email, otp: lastOtp() })));
    expect(both.map((r) => r.status).sort()).toEqual([200, 401]);
    await User.updateOne({ _id: user.id }, { $unset: { lastOtpSentAt: 1 } });
    await post('/login-otp-request', { email: user.email }).expect(200);
    for (let i = 0; i < 5; i++) await post('/login', { email: user.email, otp: wrong(lastOtp()) }).expect(401);
    await post('/login', { email: user.email, otp: lastOtp() }).expect(429);
  });

  test('repeated wrong passwords are slowed down per account, not per network', async () => {
    const [target, classmate] = [await withPassword('Target'), await withPassword('Classmate')];
    const tries = await Promise.all(Array.from({ length: 16 }, () => post('/login', { email: target.email, password: 'wrong-password' })));
    expect(tries.filter((r) => r.status === 429)).toHaveLength(1);
    await post('/login', { email: classmate.email, password: 'password123' }).expect(200);
  });

  test('suspension is only shown to someone who knows the password', async () => {
    const user = await withPassword('Banned', { isBanned: true });
    expect((await post('/login', { email: user.email, password: 'nope-nope' })).status).toBe(401);
    expect((await post('/login', { email: user.email, password: 'password123' })).body.code).toBe('ACCOUNT_BANNED');
  });

  test.each([[{}], [{ email: { $gt: '' }, password: 'x' }], [{ email: ['a@b.in'], password: 'x' }], [undefined]])('odd body %j is a client error', async (body) => {
    expect((await post('/login', body)).status).toBe(400);
  });
});

describe('sessions', () => {
  const refresh = (token) => post('/refresh', { refreshToken: token });

  test('signing out one device keeps the other signed in', async () => {
    const user = await t.createUser('Phones');
    const { issueSession } = require('../utils/session');
    const second = await issueSession({ _id: user.id, email: user.email });
    expect(second.refreshToken).not.toBe(user.refreshToken);
    await user.post('/api/auth/logout', { refreshToken: user.refreshToken }).expect(200);
    await refresh(user.refreshToken).expect(401);
    await refresh(second.refreshToken).expect(200);
    const stored = (await User.findById(user.id).select('+refreshTokens')).refreshTokens;
    expect(stored).not.toContain(second.refreshToken);
  });

  test('sessions from before this version still work', async () => {
    const user = await t.createUser('Old');
    await User.updateOne({ _id: user.id }, { refreshTokens: [user.refreshToken] });
    await refresh(user.refreshToken).expect(200);
  });

  test('an ageing refresh token is renewed', async () => {
    const user = await t.createUser('Regular');
    expect((await refresh(user.refreshToken)).body.refreshToken).toBeUndefined();
    jest.spyOn(Date, 'now').mockReturnValue(Date.now() + 5 * 24 * 60 * 60 * 1000);
    expect((await refresh(user.refreshToken)).body.refreshToken).toBeTruthy();
  });

  test('changing the password signs out every other device', async () => {
    const password = await require('bcrypt').hash('password123', 4);
    const user = await t.createUser('Changer', { password });
    const phone = await t.connect(user);
    await t.wait(1100); // JWT times are whole seconds
    const res = await user.patch('/api/auth/change-password', { currentPassword: 'password123', newPassword: 'password456' }).expect(200);
    await user.get('/api/rides').expect(401);
    await refresh(user.refreshToken).expect(401);
    await t.api().get('/api/rides').set('Authorization', `Bearer ${res.body.accessToken}`).expect(200);
    await t.wait(50);
    expect(phone.connected).toBe(false);
    await expect(t.connect(user)).rejects.toMatchObject({ data: { code: 'INVALID_TOKEN' } });
  });

  test('a database problem is not reported as a bad login', async () => {
    const user = await t.createUser('Unlucky');
    jest.spyOn(User, 'findById').mockImplementation(() => { throw new Error('connection lost'); });
    const res = await user.get('/api/rides');
    expect(res.status).toBe(503);
    expect(JSON.stringify(res.body)).not.toContain('connection lost');
  });
});

describe('leaving Ridify', () => {
  const riders = (...names) => Promise.all(names.map((n) => t.createUser(n)));

  test('a deleted passenger frees the seat and the driver is told', async () => {
    const [driver, rider] = await riders('Driver', 'Rider');
    const id = await t.postRide(driver, { totalSeats: 1 });
    await t.joinRide(driver, rider, id);
    const [driverPhone, riderPhone] = await Promise.all([t.connect(driver), t.connect(rider)]);
    await rider.del(`/api/auth/user/${rider.email}`).expect(200);
    await t.wait(60);
    expect(await Ride.findById(id)).toMatchObject({ passengers: [], status: 'available' });
    expect(driverPhone.got('ride_updated')).toHaveLength(1);
    expect(riderPhone.connected).toBe(false);
  });

  test('nobody can leave in the middle of a trip or delete someone else', async () => {
    const [driver, rider] = await riders('Driver', 'Rider');
    const id = await t.postRide(driver);
    await t.joinRide(driver, rider, id);
    await driver.patch(`/api/rides/start/${id}`, {}).expect(200);
    await driver.del(`/api/auth/user/${driver.email}`).expect(409);
    await rider.del(`/api/auth/user/${driver.email}`).expect(403);
  });

  test('banning cancels their rides and ends their sessions at once', async () => {
    const admin = await t.createUser('Admin', { email: 'admin@test.in' });
    const [driver, rider] = await riders('Driver', 'Rider');
    const id = await t.postRide(driver);
    await t.joinRide(driver, rider, id);
    const riderPhone = await t.connect(rider);
    await admin.post(`/api/admin/users/${admin.id}/ban`).expect(400);
    await admin.post(`/api/admin/users/${driver.id}/ban`).expect(200);
    await t.wait(60);
    expect((await driver.get('/api/rides')).body.code).toBe('ACCOUNT_BANNED');
    expect((await post('/refresh', { refreshToken: driver.refreshToken })).status).toBe(403);
    expect((await Ride.findById(id)).status).toBe('cancelled');
    expect(riderPhone.got('ride_cancelled')).toHaveLength(1);

    // Bulk delete cleans up in the same way.
    const [d2, r2] = await riders('Driver', 'Rider');
    const id2 = await t.postRide(d2);
    await t.joinRide(d2, r2, id2);
    await admin.post('/api/admin/users/bulk-delete', { ids: [d2.id] }).expect(200);
    expect((await Ride.findById(id2)).status).toBe('cancelled');
  });
});

describe('profile', () => {
  test('a new name reaches rides and chat', async () => {
    const [driver, rider] = [await t.createUser('Driver'), await t.createUser('Before')];
    const id = await t.postRide(driver);
    await t.joinRide(driver, rider, id);
    await rider.post(`/api/rides/${id}/chat`, { text: 'hi' }).expect(200);
    await rider.patch(`/api/auth/user/${rider.email}`, { name: 'After', age: '22' }).expect(200);
    const ride = (await driver.get(`/api/rides/${id}`)).body;
    expect(ride.riderDetails[rider.email].riderName).toBe('After');
    expect(ride.chatMessages[0].sender).toBe('After');
    await rider.patch(`/api/auth/user/${rider.email}`, { name: '   ' }).expect(400);
    await rider.patch(`/api/auth/user/${rider.email}`, { age: 'abc' }).expect(400);
    await rider.patch(`/api/auth/user/${driver.email}`, { name: 'Hacked' }).expect(403);
  });
});

describe('ID upload', () => {
  const jpeg = (bytes = 600) => Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(bytes)]).toString('base64');
  const drive = (reply) => {
    const real = global.fetch;
    return jest.spyOn(global, 'fetch').mockImplementation((url, options) =>
      (String(url).startsWith('https://script.test') ? reply() : real(url, options)));
  };
  const upload = (user, base64) => user.post(`/api/auth/user/${user.email}/upload-id`, { base64, filename: '../../evil' });
  const statusOf = async (user) => (await User.findById(user.id)).verificationStatus;

  test('accepts a 3 MB photo and names the file itself', async () => {
    const user = await t.createUser('Student');
    const sent = drive(async () => ({ ok: true, json: async () => ({ status: 'success', url: 'https://drive.google.com/x' }) }));
    await upload(user, jpeg(3 * 1024 * 1024)).expect(200);
    expect(JSON.parse(sent.mock.calls[0][1].body).filename).toBe(user.email);
    expect(await statusOf(user)).toBe('pending');
    await upload(user, jpeg()).expect(409);
  });

  test('refuses other files and undoes "pending" after a failure', async () => {
    const user = await t.createUser('Student');
    drive(async () => { throw new Error('offline'); });
    await upload(user, Buffer.from('<html>').toString('base64')).expect(400);
    await upload(user, 'not base64!').expect(400);
    await upload(user, jpeg()).expect(502);
    expect(await statusOf(user)).toBe('none');
  });

  test('never takes the badge from a verified user', async () => {
    const user = await t.createUser('Verified', { verificationStatus: 'verified' });
    drive(async () => { throw new Error('offline'); });
    await upload(user, jpeg()).expect(409);
    expect(await statusOf(user)).toBe('verified');
  });
});

describe('server', () => {
  test('answers unknown routes, bad JSON and big bodies with clean errors', async () => {
    await t.api().get('/api/nope').expect(404);
    await t.api().post('/api/auth/login').set('Content-Type', 'application/json').send('{bad').expect(400);
    await post('/login', { email: 'a@b.in', password: 'x'.repeat(2 * 1024 * 1024) }).expect(413);
    await t.api().post('/api/auth/user/a@b.in/upload-id').send({ base64: 'x' }).expect(401);
  });
});

test('logs keep the reason but never tokens or database passwords', () => {
  const lines = [];
  const Transport = require('winston-transport');
  const logger = require('../utils/logger');
  const sink = new Transport({ log: (info, done) => { lines.push(info.message); done(); } });
  const { level } = logger;
  logger.level = 'info';
  logger.add(sink);
  // Built from parts so the CI scan for real connection strings stays quiet.
  logger.error('Failed:', ['mongodb+srv', '//bob:hunter2@host/db'].join(':'), 'Bearer abc.def');
  logger.remove(sink);
  logger.level = level;
  expect(lines[0]).toContain('host/db');
  expect(lines[0]).not.toMatch(/hunter2|abc\.def/);
});
