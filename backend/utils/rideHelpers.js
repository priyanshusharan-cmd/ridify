const { emailToKey } = require('./emailKey');

const EXPIRY_BUFFER_MS = 15 * 60 * 1000; // 15 minutes buffer added on ride creation
const ACTIVE_STATUSES = ['available', 'accepted', 'full', 'started'];
const AVERAGE_SPEED_KMH = 40;
const MIN_TRIP_MS = 10 * 60 * 1000;

/**
 * Get the departure time in epoch milliseconds.
 * Prefers expiresAt (minus the expiry buffer) as it is a timezone-independent
 * timestamp created on the client side. Falls back to parsing departureTime string.
 */
function getDepartureTimeEpoch(ride) {
  if (ride.expiresAt) {
    return ride.expiresAt - EXPIRY_BUFFER_MS;
  }
  if (!ride.departureTime) return null;
  try {
    const match = ride.departureTime.match(/^(\d+)\/(\d+)\/(\d+)\s+at\s+(.+)$/i);
    if (!match) return null;
    const [, day, month, year, timeStr] = match;
    const timeMatch = timeStr.trim().match(/^(\d+):(\d+)(?:\s*(AM|PM))?$/i);
    if (!timeMatch) return null;
    let [, hour, minute, ampm] = timeMatch;
    hour = parseInt(hour, 10);
    minute = parseInt(minute, 10);
    if (ampm) {
      if (ampm.toUpperCase() === 'PM' && hour < 12) {
        hour += 12;
      } else if (ampm.toUpperCase() === 'AM' && hour === 12) {
        hour = 0;
      }
    }
    const dt = new Date(parseInt(year, 10), parseInt(month, 10) - 1, parseInt(day, 10), hour, minute);
    return dt.getTime();
  } catch (e) {
    return null;
  }
}

/** Rough driving time for a ride, used to spot clashing trips and stuck rides. */
function estimatedDurationMs(distanceKm) {
  return Math.max(MIN_TRIP_MS, ((distanceKm || 0) / AVERAGE_SPEED_KMH) * 60 * 60 * 1000);
}

/** The time span a ride keeps its driver and passengers busy, or null if unknown. */
function rideWindow(ride) {
  const duration = estimatedDurationMs(ride.totalDistance);
  if (ride.status === 'started' && ride.startedAt) {
    const start = new Date(ride.startedAt).getTime();
    return { start, end: Math.max(start + duration, Date.now()) };
  }
  const start = getDepartureTimeEpoch(ride);
  return start == null ? null : { start, end: start + duration };
}

function windowsOverlap(a, b) {
  return !!a && !!b && a.start < b.end && b.start < a.end;
}

/** An offer nobody joined before it expired. The app shows it as "Expired". */
function isExpiredOffer(ride, now = Date.now()) {
  return ride.status !== 'started' && !!ride.expiresAt && ride.expiresAt < now &&
    (ride.passengers || []).length === 0;
}

/**
 * Get rider detail from riderDetails — works with both Mongoose Maps
 * (from .findById()) and plain objects (from .lean()).
 */
function getRiderDetail(ride, email) {
  if (!ride.riderDetails) return null;
  const key = emailToKey(email);
  if (typeof ride.riderDetails.get === 'function') {
    return ride.riderDetails.get(key) || null;
  }
  return ride.riderDetails[key] || ride.riderDetails[email] || null;
}

/** Update fields of one rider's details and mark them as changed for saving. */
function updateRiderDetail(ride, email, fields) {
  const detail = getRiderDetail(ride, email);
  if (!detail) return;
  Object.assign(detail, fields);
  ride.riderDetails.set(emailToKey(email), detail);
}

/** Seats and route span of every accepted passenger still using the car. */
function occupiedSpans(ride) {
  const gone = new Set([...(ride.kicked || []), ...(ride.droppedPassengers || [])]);
  return (ride.passengers || [])
    .filter((email) => !gone.has(email))
    .map((email) => getRiderDetail(ride, email))
    .filter(Boolean)
    .map((d) => ({ start: d.startIndex, end: d.endIndex, seats: d.seats || 1 }));
}

/**
 * Sweep-line: the most seats taken at any point between two route indices.
 * Pending requests don't count, so rides stay bookable until the driver accepts.
 */
function peakOccupancy(ride, startIndex, endIndex) {
  const changes = [];
  for (const span of occupiedSpans(ride)) {
    const start = Math.max(span.start, startIndex);
    const end = Math.min(span.end, endIndex);
    if (start >= end) continue;
    changes.push({ index: start, change: span.seats }, { index: end, change: -span.seats });
  }
  // At the same point drop-offs come before pickups, so a seat that is freed
  // there can be used by the person boarding.
  changes.sort((a, b) => a.index - b.index || a.change - b.change);
  let current = 0;
  let peak = 0;
  for (const { change } of changes) {
    current += change;
    peak = Math.max(peak, current);
  }
  return peak;
}

function seatsLeftBetween(ride, startIndex, endIndex) {
  return Math.max(0, ride.totalSeats - peakOccupancy(ride, startIndex, endIndex));
}

/** True when not even one more seat fits on any stretch of the route. */
function isRideFull(ride) {
  const spans = occupiedSpans(ride);
  if (ride.routePreference === 'nonstop' || ride.routePreference === 'shared_start') {
    // Everyone boards at the start, so that is where the car is fullest.
    return spans.reduce((sum, s) => sum + s.seats, 0) >= ride.totalSeats;
  }
  const last = (ride.routePath || []).length - 1;
  const stops = [...new Set([0, last, ...spans.flatMap((s) => [s.start, s.end])])].sort((a, b) => a - b);
  return stops.slice(1).every((stop, i) => {
    const taken = spans.filter((s) => s.start <= stops[i] && s.end >= stop).reduce((sum, s) => sum + s.seats, 0);
    return taken >= ride.totalSeats;
  });
}

/** Recalculate available / accepted / full after the passenger list changed. */
function refreshStatus(ride) {
  if (!['available', 'accepted', 'full'].includes(ride.status)) return;
  if (ride.passengers.length === 0) ride.status = 'available';
  else ride.status = isRideFull(ride) ? 'full' : 'accepted';
}

/** Move every pending request to declined. Returns who was declined. */
function declineAllRequests(ride) {
  const requesters = [...ride.requests];
  for (const email of requesters) {
    if (!ride.declined.includes(email)) ride.declined.push(email);
  }
  ride.requests = [];
  return requesters;
}

/** Finish a ride: everyone on board is dropped off, no-shows are never charged. */
function completeRide(ride, now = new Date()) {
  for (const email of ride.boardedPassengers) {
    if (!ride.droppedPassengers.includes(email)) ride.droppedPassengers.push(email);
    const detail = getRiderDetail(ride, email);
    updateRiderDetail(ride, email, { boardedAt: detail?.boardedAt || ride.startedAt || now, droppedAt: now });
  }
  const noShows = ride.passengers.filter((p) => !ride.boardedPassengers.includes(p) && !ride.droppedPassengers.includes(p));
  for (const email of noShows) {
    if (!ride.kicked.includes(email)) ride.kicked.push(email);
    updateRiderDetail(ride, email, { kickedAt: now });
  }
  ride.boardedPassengers = [];
  ride.passengers = [];
  ride.arrivedAt = [];
  ride.status = 'completed';
  ride.completedAt = now;
}

/** Plain copy of a ride for clients. They never need the stored route or, outside the chat screen, the messages. */
function toClientRide(ride, { withChat = false } = {}) {
  const plain = typeof ride.toJSON === 'function' ? ride.toJSON() : { ...ride };
  delete plain.routePath;
  if (!withChat) delete plain.chatMessages;
  return plain;
}

/**
 * Build the view of a ride that a given viewer is allowed to see.
 *
 * - The driver (ride.riderEmail) sees every passenger's pickup/drop details,
 *   because they need them to plan the route.
 * - A passenger or requester sees only their own pickup/drop details; other
 *   passengers are reduced to name, seats and paid status, and nobody learns
 *   who else asked, was declined or was removed.
 * - Anyone else (search results, the global search room) sees how many seats
 *   are taken on which part of the route, but no names, emails or chat.
 *
 * Pass `{ isAdmin: true }` to skip filtering for the admin panel.
 */
function viewRideFor(rideObj, viewerEmail, { isAdmin = false } = {}) {
  if (!rideObj || typeof rideObj !== 'object') return rideObj;
  if (isAdmin) return rideObj;

  const viewer = viewerEmail ? String(viewerEmail).trim().toLowerCase() : '';
  if (viewer !== '' && viewer === rideObj.riderEmail) return rideObj;

  const view = { ...rideObj };
  const inList = (list) => Array.isArray(list) && viewer !== '' && list.includes(viewer);
  for (const key of ['requests', 'declined', 'kicked', 'cancelledRequests', 'paidPassengers', 'arrivedAt']) {
    if (Array.isArray(view[key])) view[key] = inList(view[key]) ? [viewer] : [];
  }

  const TRAVELLER_LISTS = ['passengers', 'boardedPassengers', 'droppedPassengers'];
  const travellers = new Set(TRAVELLER_LISTS.flatMap((key) => rideObj[key] || []));
  const isPassenger = viewer !== '' && travellers.has(viewer);
  const isMember = isPassenger || view.requests?.length > 0;

  // Strangers get "rider-1", "rider-2"… instead of email addresses.
  const alias = new Map([...travellers].map((email, i) => [email, isMember ? email : `rider-${i + 1}`]));
  for (const key of TRAVELLER_LISTS) {
    if (Array.isArray(view[key])) view[key] = view[key].map((email) => alias.get(email));
  }

  if (rideObj.riderDetails && typeof rideObj.riderDetails === 'object') {
    view.riderDetails = {};
    for (const [email, details] of Object.entries(rideObj.riderDetails)) {
      if (viewer !== '' && email === viewer) view.riderDetails[email] = details;
      else if (!details || !travellers.has(email)) continue;
      else if (isMember) view.riderDetails[email] = { riderName: details.riderName, paid: details.paid, seats: details.seats };
      else view.riderDetails[alias.get(email)] = { seats: details.seats, startIndex: details.startIndex, endIndex: details.endIndex };
    }
  }

  if (!isMember) {
    delete view.riderEmail;
    delete view.seatAllocations;
  }
  if (!isPassenger) delete view.chatMessages;

  return view;
}

/** True when the user takes part in the ride as driver, passenger or requester. */
function isRideMember(ride, email) {
  if (!ride || !email) return false;
  const e = String(email).trim().toLowerCase();
  return ride.riderEmail === e ||
    (ride.passengers || []).includes(e) ||
    (ride.boardedPassengers || []).includes(e) ||
    (ride.droppedPassengers || []).includes(e) ||
    (ride.requests || []).includes(e);
}

/** Validate a lat/lng pair coming from a client. Returns {lat, lng} or null. */
function parseCoords(lat, lng) {
  const toNumber = (v) => (typeof v === 'number' || (typeof v === 'string' && v.trim() !== '') ? Number(v) : NaN);
  const la = toNumber(lat);
  const ln = toNumber(lng);
  if (!Number.isFinite(la) || !Number.isFinite(ln)) return null;
  if (la < -90 || la > 90 || ln < -180 || ln > 180) return null;
  return { lat: la, lng: ln };
}

module.exports = {
  ACTIVE_STATUSES,
  EXPIRY_BUFFER_MS,
  getDepartureTimeEpoch,
  estimatedDurationMs,
  rideWindow,
  windowsOverlap,
  isExpiredOffer,
  getRiderDetail,
  updateRiderDetail,
  peakOccupancy,
  seatsLeftBetween,
  isRideFull,
  refreshStatus,
  declineAllRequests,
  completeRide,
  toClientRide,
  viewRideFor,
  isRideMember,
  parseCoords,
};
