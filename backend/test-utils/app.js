/** Starts the real server (HTTP + sockets) on a throwaway in-memory database. */
process.env.NODE_ENV = 'test';
process.env.MONGO_URI = 'unused: start() connects to the in-memory database';
process.env.JWT_SECRET = 'test-secret';
process.env.JWT_REFRESH_SECRET = 'test-refresh-secret';
process.env.ADMIN_SECRET = 'test-admin-secret';
process.env.ADMIN_EMAILS = 'admin@test.in';
process.env.BCRYPT_ROUNDS = '4';
process.env.LOG_LEVEL = 'silent';
process.env.ALLOWED_EMAIL_DOMAIN = '';
process.env.MAX_FARE = '9999';
process.env.GOOGLE_APPS_SCRIPT_URL = 'https://script.test/exec';

const mongoose = require('mongoose');
const request = require('supertest');
const { io: ioClient } = require('socket.io-client');
const { MongoMemoryServer } = require('mongodb-memory-server');

let mongo;
let server;
let port;
const sockets = [];

async function start() {
  mongo = await MongoMemoryServer.create();
  // Supply Node OS directly because Jest runs CommonJS without VM module imports.
  await mongoose.connect(mongo.getUri(), { runtimeAdapters: { os: require('node:os') } });
  jest.doMock('../config/db', () => async () => {}); // already connected above
  ({ server } = require('../server'));
  await Promise.all(['ride', 'user', 'OtpVerification'].map((m) => require(`../models/${m}`).init()));
  await new Promise((resolve) => server.listen(0, resolve));
  port = server.address().port;
}

async function stop() {
  while (sockets.length) sockets.pop().close();
  await new Promise((resolve) => server.close(resolve));
  await mongoose.disconnect();
  await mongo.stop();
}

let count = 0;
/** Create a signed-in user. Returns their email and shorthands for requests. */
async function createUser(name = 'User', fields = {}) {
  const User = require('../models/user');
  const { issueSession } = require('../utils/session');
  const email = fields.email || `${name.toLowerCase().replace(/\W/g, '')}${++count}@test.in`;
  const user = await User.create({ name, email, age: '20', password: 'not-a-real-hash', ...fields });
  const session = await issueSession(user);
  const call = (method) => (path, body) =>
    request(server)[method](path).set('Authorization', `Bearer ${session.accessToken}`).send(body);
  return { id: String(user._id), email, name, ...session, get: call('get'), post: call('post'), patch: call('patch'), del: call('delete') };
}

/** Connect a real socket and record everything it receives. */
function connect(user, token = user.accessToken) {
  return new Promise((resolve, reject) => {
    const socket = ioClient(`http://localhost:${port}`, { auth: { token }, transports: ['websocket'], forceNew: true, reconnection: false });
    sockets.push(socket);
    socket.received = [];
    socket.onAny((event, data) => socket.received.push({ event, data }));
    socket.got = (event) => socket.received.filter((e) => e.event === event).map((e) => e.data);
    socket.on('connect', () => setTimeout(() => resolve(socket), 60)); // let room joins finish
    socket.on('connect_error', reject);
  });
}

const wait = (ms) => new Promise((r) => setTimeout(r, ms));

// A straight 22 km road going east, one point every ~110 m.
const START = { lat: 12.9, lng: 77.5 };
const point = (km) => ({ lat: START.lat, lng: START.lng + km / 108.5 });
const ROUTE = Array.from({ length: 201 }, (_, i) => point(i * 0.11));

function rideBody(overrides = {}) {
  const departure = overrides.departureEpoch ?? Date.now();
  const d = new Date(departure);
  return {
    pickupLocation: 'Hostel', pickupLat: ROUTE[0].lat, pickupLng: ROUTE[0].lng,
    destination: 'College', destLat: ROUTE.at(-1).lat, destLng: ROUTE.at(-1).lng,
    departureTime: `${d.getDate()}/${d.getMonth() + 1}/${d.getFullYear()} at 9:00 AM`,
    departureEpoch: departure,
    fare: 100, vehicleType: 'Sedan', totalSeats: 2, routePath: ROUTE, totalDistance: 22,
    routePreference: 'flexible',
    ...overrides,
  };
}

/** Trip along the test road between two kilometre marks. */
const tripBody = (fromKm, toKm, overrides = {}) => ({
  seats: 1,
  pickupLat: point(fromKm).lat, pickupLng: point(fromKm).lng, pickupLocation: `km ${fromKm}`,
  destLat: point(toKm).lat, destLng: point(toKm).lng, destination: `km ${toKm}`,
  ...overrides,
});

const searchPath = (fromKm, toKm, extra = '') => {
  const t = tripBody(fromKm, toKm);
  return `/api/rides/search?lat=${t.pickupLat}&lng=${t.pickupLng}&destLat=${t.destLat}&destLng=${t.destLng}&seats=1&radius=1000${extra}`;
};

async function postRide(driver, overrides) {
  const res = await driver.post('/api/rides', rideBody(overrides));
  if (res.status !== 201) throw new Error(`createRide: ${res.status} ${res.body.error}`);
  return res.body.ride._id;
}

/** Request and accept a seat. */
async function joinRide(driver, rider, rideId, fromKm = 0, toKm = 22, overrides) {
  const asked = await rider.patch(`/api/rides/request/${rideId}`, tripBody(fromKm, toKm, overrides));
  if (asked.status !== 200) throw new Error(`requestRide: ${asked.status} ${asked.body.error}`);
  const accepted = await driver.patch(`/api/rides/accept/${rideId}/${encodeURIComponent(rider.email)}`, {});
  if (accepted.status !== 200) throw new Error(`acceptRider: ${accepted.status} ${accepted.body.error}`);
}

module.exports = { start, stop, createUser, connect, wait, point, ROUTE, rideBody, tripBody, searchPath, postRide, joinRide, api: () => request(server) };
