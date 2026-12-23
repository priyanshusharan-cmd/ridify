/**
 * Matches a rider's pickup and drop to a driver's route, and prices the part
 * they ride. Search and booking both use this, so the fare a rider sees is the
 * fare they are charged and neither can be changed by the client.
 */
const MIN_RIDE_DISTANCE_KM = parseFloat(process.env.MIN_RIDE_DISTANCE_KM) || 1.5;
const METRES_PER_DEGREE = 111320;
// How much further than its closest point a rider may be matched. Only needed
// for routes that pass the same place twice (loops, out-and-back trips).
const LOOP_SLACK_M = 300;

const toRad = (deg) => (deg * Math.PI) / 180;

function haversineKm(a, b) {
  const s = Math.sin(toRad(b.lat - a.lat) / 2) ** 2 +
    Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(toRad(b.lng - a.lng) / 2) ** 2;
  return 2 * 6371.0088 * Math.asin(Math.min(1, Math.sqrt(s)));
}

/** Distance in km from the start of the path to each of its points. */
function cumulativeKm(path) {
  const out = [0];
  for (let i = 1; i < path.length; i++) out.push(out[i - 1] + haversineKm(path[i - 1], path[i]));
  return out;
}

/**
 * Metres from `p` to each path point, counting the road between points: a rider
 * halfway along a long straight stretch is next to the route even though both
 * of its end points are far away.
 */
function metresToPath(path, p) {
  const kx = METRES_PER_DEGREE * Math.cos(toRad(p.lat));
  const xy = path.map((q) => [(q.lng - p.lng) * kx, (q.lat - p.lat) * METRES_PER_DEGREE]);
  const out = xy.map(([x, y]) => Math.hypot(x, y));
  for (let i = 1; i < xy.length; i++) {
    const [ax, ay] = xy[i - 1];
    const dx = xy[i][0] - ax;
    const dy = xy[i][1] - ay;
    const len2 = dx * dx + dy * dy;
    if (len2 === 0) continue;
    const t = Math.max(0, Math.min(1, -(ax * dx + ay * dy) / len2));
    const nearer = t < 0.5 ? i - 1 : i;
    out[nearer] = Math.min(out[nearer], Math.hypot(ax + t * dx, ay + t * dy));
  }
  return out;
}

/** The closest point of each separate pass by a place, ignoring passes that are too far off. */
function passes(metres, maxM, slackM) {
  const limit = Math.min(maxM, Math.min(...metres) + slackM);
  const found = [];
  let inPass = false;
  metres.forEach((m, i) => {
    if (m > limit) inPass = false;
    else if (!inPass) {
      inPass = true;
      found.push(i);
    } else if (m < metres[found.at(-1)]) found[found.length - 1] = i;
  });
  return found;
}

/** The shortest ride from a pass by the pickup to a later pass by the drop. */
function shortestPair(pickups, drops, along) {
  let best = null;
  for (const startIndex of pickups) {
    for (const endIndex of drops) {
      const km = along[endIndex] - along[startIndex];
      if (endIndex > startIndex && (!best || km < best.km)) best = { startIndex, endIndex, km };
    }
  }
  return best;
}

/**
 * @returns {{startIndex, endIndex, distanceKm, fare}|null} null when the trip
 * doesn't fit this ride. `fare` is per seat.
 */
function matchRideSegment(ride, pickup, drop, radiusM) {
  const path = ride.routePath;
  if (!Array.isArray(path) || path.length < 2) return null;

  const along = cumulativeKm(path);
  const last = path.length - 1;
  const lengthKm = along[last];
  if (!(lengthKm > 0)) return null;

  // Long routes are stored with fewer points, so the drawn line can sit a
  // little off the real road. Allow for that on top of the walking radius.
  const spacingM = (lengthKm * 1000) / last;
  const maxM = radiusM + spacingM;
  const toPickup = metresToPath(path, pickup);
  const toDrop = metresToPath(path, drop);

  let startIndex;
  let endIndex;
  if (ride.routePreference === 'nonstop') {
    // The car only stops at its own start and end.
    if (toPickup[0] > maxM || toDrop[last] > maxM) return null;
    startIndex = 0;
    endIndex = last;
  } else if (ride.routePreference === 'shared_start') {
    // Everyone boards at the start and gets off anywhere on the way.
    if (toPickup[0] > maxM) return null;
    endIndex = toDrop.indexOf(Math.min(...toDrop.slice(1)), 1);
    if (endIndex < 1 || toDrop[endIndex] > maxM) return null;
    startIndex = 0;
  } else {
    const slackM = LOOP_SLACK_M + spacingM;
    const pair = shortestPair(passes(toPickup, maxM, slackM), passes(toDrop, maxM, slackM), along);
    if (!pair) return null;
    ({ startIndex, endIndex } = pair);
  }

  const share = (along[endIndex] - along[startIndex]) / lengthKm;
  const distanceKm = share * (ride.totalDistance || lengthKm);
  if (distanceKm < MIN_RIDE_DISTANCE_KM) return null;

  // 99% or more counts as the whole route, to avoid rounding losses.
  const fare = share >= 0.99 ? ride.fare : Math.max(1, Math.round(ride.fare * share));
  return { startIndex, endIndex, distanceKm, fare };
}

module.exports = { MIN_RIDE_DISTANCE_KM, haversineKm, cumulativeKm, matchRideSegment };
