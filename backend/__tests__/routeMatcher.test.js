const { matchRideSegment } = require('../utils/routeMatcher');

// A road going east at the equator: 1 degree is about 111.2 km.
const at = (km, northKm = 0) => ({ lat: northKm / 111.2, lng: km / 111.2 });
const road = (km, step) => Array.from({ length: Math.round(km / step) + 1 }, (_, i) => at(i * step));
const ride = (routePath, routePreference = 'flexible') => ({ routePath, routePreference, fare: 200 });

test('prices the share of the route that is ridden', () => {
  expect(matchRideSegment(ride(road(50, 0.1)), at(10), at(30), 500)).toMatchObject({ startIndex: 100, endIndex: 300, fare: 80 });
  expect(matchRideSegment(ride(road(50, 0.1)), at(0), at(50), 500).fare).toBe(200);
});

test('matches riders beside a long straight stretch with few points', () => {
  expect(matchRideSegment(ride([at(0), at(1), at(40), at(41)]), at(20, 0.4), at(41), 500)).not.toBeNull();
});

test('refuses the wrong direction even when both points are near each other', () => {
  expect(matchRideSegment(ride(road(50, 0.1)), at(5), at(3), 2000)).toBeNull();
});

test('finds the right leg of an out-and-back trip', () => {
  const loop = [...road(20, 0.1), ...road(20, 0.1).reverse().slice(1)];
  const back = matchRideSegment(ride(loop), at(15), at(5), 500);
  expect(back.startIndex).toBe(250);
  expect(back.endIndex).toBe(350);
});

test('nonstop rides only stop at their own ends', () => {
  const nonstop = ride(road(100, 0.5), 'nonstop');
  expect(matchRideSegment(nonstop, at(0.5), at(99.6), 1000)).toMatchObject({ startIndex: 0, endIndex: 200, fare: 200 });
  expect(matchRideSegment(nonstop, at(8), at(100), 1000)).toBeNull(); // the car drives past
});

test('shared-start rides pick up at the start and drop anywhere', () => {
  const shared = ride(road(100, 0.5), 'shared_start');
  expect(matchRideSegment(shared, at(0.3), at(50), 1000)).toMatchObject({ startIndex: 0, endIndex: 100, fare: 100 });
  expect(matchRideSegment(shared, at(20), at(50), 1000)).toBeNull();
});

test('refuses trips that are too short or off the route', () => {
  expect(matchRideSegment(ride(road(50, 0.1)), at(10), at(11), 500)).toBeNull();
  expect(matchRideSegment(ride(road(50, 0.1)), at(10, 5), at(30), 500)).toBeNull();
  expect(matchRideSegment(ride([at(1), at(1)]), at(1), at(1), 500)).toBeNull();
});
