const t = require('../test-utils/app');

let Ride;
beforeAll(async () => { await t.start(); Ride = require('../models/ride'); }, 120000);
afterAll(() => t.stop());
beforeEach(() => Ride.deleteMany({}));

const act = (user, action, rideId, target) => user.patch(`/api/rides/${action}/${rideId}/${encodeURIComponent(target.email)}`, {});
const HOUR = 60 * 60 * 1000;

describe('creating a ride', () => {
  test('ignores fields a client must not set', async () => {
    const [driver, victim] = [await t.createUser('Driver'), await t.createUser('Victim')];
    const res = await driver.post('/api/rides', t.rideBody({
      status: 'completed', riderName: 'Someone Else', riderEmail: victim.email, driverVerificationStatus: 'verified',
      passengers: [victim.email], droppedPassengers: [victim.email], paidPassengers: [victim.email], optimisticLock: 99,
      chatMessages: [{ sender: 'Victim', senderEmail: victim.email, text: 'forged' }],
      riderDetails: { x: { fare: 5000 } },
    }));
    expect(res.status).toBe(201);
    const ride = await Ride.findById(res.body.ride._id).lean();
    expect(ride).toMatchObject({ status: 'available', riderName: 'Driver', riderEmail: driver.email, driverVerificationStatus: 'none', passengers: [], droppedPassengers: [], paidPassengers: [], optimisticLock: 0 });
    expect(ride.chatMessages).toHaveLength(0);
    expect(ride.riderDetails).toEqual({});
  });

  test.each([
    ['five seats in a sedan', { totalSeats: 5 }],
    ['two seats on a bike', { vehicleType: 'Bike', totalSeats: 2 }],
    ['a prototype key as vehicle', { vehicleType: 'constructor' }],
    ['a fare over the limit', { fare: 10000 }],
    ['a zero fare', { fare: 0 }],
    ['a departure three weeks away', { departureEpoch: Date.now() + 21 * 24 * HOUR }],
    ['a route with broken points', { routePath: [{ lat: 1, lng: 1 }, null] }],
    ['a route with text coordinates', { routePath: [{ lat: 'x', lng: 1 }, { lat: 1, lng: 1 }] }],
    ['a 100 m trip', { routePath: t.ROUTE.slice(0, 2), totalDistance: 50 }],
    ['no destination name', { destination: '   ' }],
    ['a nonsense departure text', { departureTime: '.*' }],
  ])('refuses %s', async (_, overrides) => {
    const res = await (await t.createUser('Driver')).post('/api/rides', t.rideBody(overrides));
    expect(res.status).toBe(400);
    expect(res.body.error.length).toBeLessThanOrEqual(100); // longer messages are hidden by the app
  });

  test('replaces an impossible distance with the length of the route', async () => {
    const id = await t.postRide(await t.createUser('Driver'), { totalDistance: 5000 });
    expect((await Ride.findById(id)).totalDistance).toBeCloseTo(22, 0);
  });

  test('one person cannot offer two rides at the same time', async () => {
    const driver = await t.createUser('Driver');
    await t.postRide(driver);
    expect((await driver.post('/api/rides', t.rideBody())).status).toBe(409);
    expect((await driver.post('/api/rides', t.rideBody({ departureEpoch: Date.now() + 3 * HOUR }))).status).toBe(201);
  });

  test('an expired offer nobody joined does not block a new one', async () => {
    const driver = await t.createUser('Driver');
    const id = await t.postRide(driver);
    await Ride.updateOne({ _id: id }, { expiresAt: Date.now() - 1000 });
    expect((await driver.post('/api/rides', t.rideBody())).status).toBe(201);
  });
});

describe('searching', () => {
  test('strangers see seats and prices but no emails, names of riders, route or chat', async () => {
    const [driver, rider, stranger] = await Promise.all(['Driver', 'Rider', 'Stranger'].map((n) => t.createUser(n)));
    const id = await t.postRide(driver);
    await t.joinRide(driver, rider, id, 0, 10);
    const res = await stranger.get(t.searchPath(0, 22));
    expect(res.body).toHaveLength(1);
    expect(res.body[0]).toMatchObject({ riderName: 'Driver', computedFare: 100, computedSeatsLeft: 1 });
    expect(JSON.stringify(res.body)).not.toMatch(/@test\.in|routePath|chatMessages|"Rider"/);
  });

  test('counts seats per stretch of road', async () => {
    const [driver, a, b, stranger] = await Promise.all(['Driver', 'A', 'B', 'S'].map((n) => t.createUser(n)));
    const id = await t.postRide(driver);
    await t.joinRide(driver, a, id, 0, 10);
    await t.joinRide(driver, b, id, 0, 10);
    expect((await stranger.get(t.searchPath(0, 10))).body).toHaveLength(0);
    const later = (await stranger.get(t.searchPath(11, 22))).body;
    expect(later).toHaveLength(1);
    expect(later[0].computedSeatsLeft).toBe(2);
    expect(later[0].computedFare).toBe(50);
  });

  test('does not match the wrong direction', async () => {
    await t.postRide(await t.createUser('Driver'));
    expect((await (await t.createUser('S')).get(t.searchPath(20, 2))).body).toHaveLength(0);
  });

  test('a chosen time also finds rides just after midnight', async () => {
    const midnight = new Date(); midnight.setHours(24, 10, 0, 0);
    const wanted = midnight.getTime() - 25 * 60 * 1000;
    await t.postRide(await t.createUser('Driver'), { departureEpoch: midnight.getTime() });
    const d = new Date(wanted);
    const date = encodeURIComponent(`${d.getDate()}/${d.getMonth() + 1}/${d.getFullYear()}`);
    const res = await (await t.createUser('S')).get(t.searchPath(0, 22, `&date=${date}&searchTimeEpoch=${wanted}`));
    expect(res.body).toHaveLength(1);
  });

  test('survives hostile input', async () => {
    const user = await t.createUser('S');
    expect((await user.get(t.searchPath(0, 22, '&date=(((((a%2B)%2B)%2B&vehicle=__proto__'))).status).toBe(200);
    expect((await user.get(t.searchPath(0, 22, '&vehicle=a&vehicle=b&date=1&date=2'))).status).toBe(200);
    expect((await user.get('/api/rides/search?lat=&lng=&destLat=&destLng=')).status).toBe(400);
    expect((await user.get('/api/rides/search?lat=999&lng=1&destLat=1&destLng=1')).status).toBe(400);
  });
});

describe('requesting a seat', () => {
  test('the server decides fare, span and name', async () => {
    const [driver, rider] = [await t.createUser('Driver'), await t.createUser('Real Name')];
    const id = await t.postRide(driver);
    const res = await rider.patch(`/api/rides/request/${id}`, t.tripBody(0, 11, {
      seats: '2', computedFare: 1, computedDistance: 0, startIndex: 0, endIndex: 1, riderName: 'Fake',
    }));
    expect(res.status).toBe(200);
    const detail = (await driver.get(`/api/rides/${id}`)).body.riderDetails[rider.email];
    expect(detail).toMatchObject({ fare: 50, seats: 2, riderName: 'Real Name', startIndex: 0, endIndex: 100 });
  });

  test('refuses a pickup far from the route, bad seats and full cars', async () => {
    const [driver, rider] = [await t.createUser('Driver'), await t.createUser('Rider')];
    const id = await t.postRide(driver);
    const ask = (o) => rider.patch(`/api/rides/request/${id}`, t.tripBody(0, 22, o));
    expect((await ask({ pickupLat: 20 })).status).toBe(400);
    expect((await ask({ seats: 0 })).status).toBe(400);
    expect((await ask({ seats: { $gt: 0 } })).status).toBe(400);
    expect((await ask({ seats: 3 })).status).toBe(400);
    expect((await driver.patch(`/api/rides/request/${id}`, t.tripBody(0, 22))).status).toBe(400);
  });

  test('requests sent at the same moment are all kept', async () => {
    const driver = await t.createUser('Driver');
    const riders = await Promise.all(['A', 'B', 'C', 'D'].map((n) => t.createUser(n)));
    const id = await t.postRide(driver);
    const all = await Promise.all(riders.map((r) => r.patch(`/api/rides/request/${id}`, t.tripBody(0, 22))));
    expect(all.map((r) => r.status)).toEqual([200, 200, 200, 200]);
    expect((await Ride.findById(id)).requests.sort()).toEqual(riders.map((r) => r.email).sort());
  });

  test('asking again after withdrawing is not shown as cancelled', async () => {
    const [driver, rider] = [await t.createUser('Driver'), await t.createUser('Rider')];
    const id = await t.postRide(driver);
    await rider.patch(`/api/rides/request/${id}`, t.tripBody(0, 22));
    expect((await act(rider, 'decline', id, rider)).status).toBe(200);
    expect((await rider.get('/api/rides')).body.rides[0].cancelledRequests).toEqual([rider.email]);
    await t.joinRide(driver, rider, id);
    expect((await Ride.findById(id)).cancelledRequests).toHaveLength(0);
  });

  test('other requesters stay private', async () => {
    const [driver, a, b] = await Promise.all(['Driver', 'A', 'B'].map((n) => t.createUser(n)));
    const id = await t.postRide(driver);
    await a.patch(`/api/rides/request/${id}`, t.tripBody(0, 22));
    await b.patch(`/api/rides/request/${id}`, t.tripBody(0, 22));
    const seenByA = (await a.get(`/api/rides/${id}`)).body;
    expect(seenByA.requests).toEqual([a.email]);
    expect(JSON.stringify(seenByA)).not.toContain(b.email);
    expect((await driver.get(`/api/rides/${id}`)).body.requests).toHaveLength(2);
  });
});

describe('accepting', () => {
  test('two accepts at once cannot sell the same seat', async () => {
    const [driver, a, b] = await Promise.all(['Driver', 'A', 'B'].map((n) => t.createUser(n)));
    const id = await t.postRide(driver, { totalSeats: 1 });
    await a.patch(`/api/rides/request/${id}`, t.tripBody(0, 22));
    await b.patch(`/api/rides/request/${id}`, t.tripBody(0, 22));
    const results = await Promise.all([act(driver, 'accept', id, a), act(driver, 'accept', id, b)]);
    expect(results.map((r) => r.status).sort()).toEqual([200, 400]);
    const ride = await Ride.findById(id);
    expect(ride.passengers).toHaveLength(1);
    expect(ride.declined).toHaveLength(1);
    expect(ride.status).toBe('full');
  });

  test('a rider gets one seat at a time: clashing requests are withdrawn', async () => {
    const [d1, d2, d3, rider] = await Promise.all(['D1', 'D2', 'D3', 'Rider'].map((n) => t.createUser(n)));
    const [now, clash, evening] = [await t.postRide(d1), await t.postRide(d2), await t.postRide(d3, { departureEpoch: Date.now() + 5 * HOUR })];
    for (const id of [clash, evening]) await rider.patch(`/api/rides/request/${id}`, t.tripBody(0, 22));
    await t.joinRide(d1, rider, now);
    expect((await Ride.findById(clash)).requests).toEqual([]);
    expect((await Ride.findById(evening)).requests).toEqual([rider.email]);
    expect((await rider.patch(`/api/rides/request/${clash}`, t.tripBody(0, 22))).body.code).toBe('RIDE_CLASH');
  });

  test('only the driver can accept, and only while the ride is open', async () => {
    const [driver, rider, other] = await Promise.all(['Driver', 'Rider', 'Other'].map((n) => t.createUser(n)));
    const id = await t.postRide(driver);
    await rider.patch(`/api/rides/request/${id}`, t.tripBody(0, 22));
    expect((await act(rider, 'accept', id, rider)).status).toBe(403);
    expect((await act(other, 'accept', id, rider)).status).toBe(403);
    await Ride.updateOne({ _id: id }, { status: 'cancelled' });
    expect((await act(driver, 'accept', id, rider)).status).toBe(400);
  });
});

describe('the trip', () => {
  async function started(preference = 'flexible', seats = 1) {
    const [driver, rider] = [await t.createUser('Driver'), await t.createUser('Rider')];
    const id = await t.postRide(driver, { routePreference: preference });
    await t.joinRide(driver, rider, id, 0, 22, { seats });
    expect((await driver.patch(`/api/rides/start/${id}`, {})).status).toBe(200);
    return { driver, rider, id };
  }

  test('from start to payment, with live events and the fare for all seats', async () => {
    const { driver, rider, id } = await started('flexible', 2);
    const [driverPhone, riderPhone] = await Promise.all([t.connect(driver), t.connect(rider)]);
    expect((await act(rider, 'board', id, rider)).status).toBe(400); // driver not there yet
    expect((await act(driver, 'arrive', id, rider)).status).toBe(200);
    expect((await act(rider, 'board', id, rider)).status).toBe(200);
    expect((await act(rider, 'pay', id, driver)).status).toBe(403);
    expect((await driver.patch(`/api/rides/end/${id}`, {})).status).toBe(400); // still in the car
    expect((await act(driver, 'dropoff', id, rider)).status).toBe(200);
    expect((await driver.patch(`/api/rides/end/${id}`, {})).status).toBe(200);
    expect((await act(rider, 'pay', id, rider)).status).toBe(200);
    expect((await act(rider, 'pay', id, rider)).status).toBe(400);
    await t.wait(80);
    expect(riderPhone.got('passenger_dropped')).toEqual([expect.objectContaining({ fare: 200, riderName: rider.email })]);
    for (const event of ['driver_arrived', 'passenger_boarded', 'passenger_dropped', 'ride_ended', 'passenger_paid']) {
      expect([event, driverPhone.got(event).length]).toEqual([event, 1]); // once each, never doubled
    }
    expect(driverPhone.got('ride_ended')[0].ride.routePath).toBeUndefined();
  });

  test('nobody can board someone else', async () => {
    const { rider, id } = await started();
    const stranger = await t.createUser('Stranger');
    const res = await act(stranger, 'board', id, rider);
    expect(res.status).toBe(403);
    expect((await Ride.findById(id)).boardedPassengers).toHaveLength(0);
  });

  test('a no-show is never charged', async () => {
    const { driver, rider, id } = await started('nonstop');
    expect((await driver.patch(`/api/rides/end/${id}`, {})).status).toBe(400);
    expect((await driver.patch(`/api/rides/end/${id}?force=true`, {})).status).toBe(200);
    const ride = await Ride.findById(id);
    expect(ride.droppedPassengers).toHaveLength(0);
    expect(ride.kicked).toEqual([rider.email]);
    expect((await act(rider, 'pay', id, rider)).status).toBe(400);
  });

  test('cannot start empty, far too early, or while driving another ride', async () => {
    const [driver, a, b] = await Promise.all(['Driver', 'A', 'B'].map((n) => t.createUser(n)));
    const now = await t.postRide(driver);
    expect((await driver.patch(`/api/rides/start/${now}`, {})).status).toBe(400);
    await t.joinRide(driver, a, now);
    const soon = await t.postRide(driver, { departureEpoch: Date.now() + 1.5 * HOUR });
    const tomorrow = await t.postRide(driver, { departureEpoch: Date.now() + 24 * HOUR });
    await t.joinRide(driver, b, soon);
    await t.joinRide(driver, b, tomorrow);
    expect((await driver.patch(`/api/rides/start/${tomorrow}`, {})).body.error).toMatch(/2 hours/);
    expect((await driver.patch(`/api/rides/start/${now}`, {})).status).toBe(200);
    expect((await driver.patch(`/api/rides/start/${soon}`, {})).status).toBe(409);
    expect((await driver.patch(`/api/rides/cancel/${now}`, {})).status).toBe(400);
  });

  test('a kicked rider frees the seat and is told once', async () => {
    const [driver, rider] = [await t.createUser('Driver'), await t.createUser('Rider')];
    const id = await t.postRide(driver, { totalSeats: 1 });
    await t.joinRide(driver, rider, id);
    const phone = await t.connect(rider);
    expect((await act(driver, 'kick', id, rider)).status).toBe(200);
    await t.wait(60);
    expect(phone.got('passenger_kicked')).toHaveLength(1);
    expect((await Ride.findById(id)).status).toBe('available');
  });
});

describe('search room', () => {
  test('browsers hear about new and changed rides without personal data', async () => {
    const [driver, rider, browser] = await Promise.all(['Driver', 'Rider', 'Browser'].map((n) => t.createUser(n)));
    const phone = await t.connect(browser);
    phone.emit('join_global_search_room'); // sent right after connecting
    await t.wait(40);
    const id = await t.postRide(driver);
    await t.joinRide(driver, rider, id);
    await t.wait(60);
    expect(phone.got('ride_created')).toEqual([{ rideId: id, publicView: true }]);
    expect(phone.got('ride_updated')[0]).toMatchObject({ publicView: true, ride: { passengers: ['rider-1'] } });
    expect(JSON.stringify(phone.received)).not.toContain('@test.in');
  });
});

describe('chat', () => {
  test('keeps text readable, trims quotes, and is only for people on the ride', async () => {
    const [driver, rider, stranger] = await Promise.all(['Driver', 'Rider', 'Stranger'].map((n) => t.createUser(n)));
    const id = await t.postRide(driver);
    await t.joinRide(driver, rider, id);
    const say = (user, body) => user.post(`/api/rides/${id}/chat`, body);
    const res = await say(rider, { text: 'Tom & Jerry <3 <scr<b>ipt src=x>"ok"</script>', replyTo: { sender: 'x'.repeat(900), text: 'y'.repeat(9000) } });
    expect(res.body.message.text).toBe('Tom & Jerry <3 "ok"');
    expect(res.body.message.replyTo.text).toHaveLength(300);
    expect(res.body.message.replyTo.sender).toHaveLength(200);
    expect((await say(stranger, { text: 'hi' })).status).toBe(403);
    expect((await say(rider, { text: '<b></b>' })).status).toBe(400);
    expect((await say(rider, { text: { a: 1 } })).status).toBe(400);
    expect((await say(rider, { text: 'z'.repeat(1001) })).status).toBe(400);
    expect((await stranger.get(`/api/rides/${id}`)).status).toBe(403);
  });

  test('messages sent together are all saved and the history never blocks', async () => {
    const [driver, rider] = [await t.createUser('Driver'), await t.createUser('Rider')];
    const id = await t.postRide(driver);
    await t.joinRide(driver, rider, id);
    await Ride.updateOne({ _id: id }, { $set: { chatMessages: Array.from({ length: 500 }, (_, i) => ({ sender: 'Rider', senderEmail: rider.email, text: `old ${i}` })) } });
    const sent = await Promise.all([1, 2, 3].map((n) => driver.post(`/api/rides/${id}/chat`, { text: `new ${n}` })));
    expect(sent.map((r) => r.status)).toEqual([200, 200, 200]);
    const { chatMessages } = await Ride.findById(id);
    expect(chatMessages).toHaveLength(500);
    expect(chatMessages.slice(-3).map((m) => m.text).sort()).toEqual(['new 1', 'new 2', 'new 3']);
  });
});

describe('my rides', () => {
  test('admins get their own rides too, and odd paging is safe', async () => {
    const [driver, admin] = [await t.createUser('Driver'), await t.createUser('Admin', { email: 'admin@test.in' })];
    await t.postRide(driver);
    expect((await admin.get('/api/rides')).body.rides).toHaveLength(0);
    expect((await admin.get('/api/admin/rides')).body.rides).toHaveLength(1);
    expect((await driver.get('/api/rides?limit=-5&page=-2')).body.rides).toHaveLength(1);
    expect((await driver.get('/api/rides/not-an-id')).status).toBe(400);
    expect((await driver.get('/api/admin/rides')).status).toBe(403);
  });
});

describe('forgotten rides', () => {
  const { sweepRides } = require('../utils/rideSweeper');
  const bus = () => ({ emitRideEvent: jest.fn(), emitRidePublic: jest.fn(), emitToUser: jest.fn(), removeUserFromRide: jest.fn() });

  test('are cancelled when they never started and finished when someone travelled', async () => {
    const [d1, d2, d3, a, b, c] = await Promise.all(['D1', 'D2', 'D3', 'A', 'B', 'C'].map((n) => t.createUser(n)));
    const [idle, stuck, longTrip] = [await t.postRide(d1), await t.postRide(d2, { routePreference: 'nonstop' }), await t.postRide(d3)];
    await t.joinRide(d1, a, idle);
    await t.joinRide(d2, b, stuck);
    await t.joinRide(d3, c, longTrip);
    for (const [d, id] of [[d2, stuck], [d3, longTrip]]) expect((await d.patch(`/api/rides/start/${id}`, {})).status).toBe(200);
    expect((await act(b, 'board', stuck, b)).status).toBe(200);
    const ago = (h) => Date.now() - h * HOUR;
    await Ride.updateOne({ _id: idle }, { expiresAt: ago(4) });
    await Ride.updateOne({ _id: stuck }, { startedAt: new Date(ago(8)) });
    await Ride.updateOne({ _id: longTrip }, { startedAt: new Date(ago(8)), totalDistance: 600 });

    const events = bus();
    expect(await sweepRides(events)).toBe(2);
    expect((await Ride.findById(idle)).status).toBe('cancelled');
    expect(await Ride.findById(stuck)).toMatchObject({ status: 'completed', droppedPassengers: [b.email] });
    expect((await Ride.findById(longTrip)).status).toBe('started');
    expect(events.emitRideEvent.mock.calls.map((x) => x[1]).sort()).toEqual(['ride_cancelled', 'ride_ended']);
    expect(await sweepRides(bus())).toBe(0);
  });
});
