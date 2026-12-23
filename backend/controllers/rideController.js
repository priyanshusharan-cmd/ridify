const logger = require('../utils/logger');
const Ride = require('../models/ride');
const { cleanText } = require('../utils/validators');
const { emailToKey, keyToEmail } = require('../utils/emailKey');
const { HttpError, handle } = require('../utils/httpError');
const { mutateRide, findClashingRide } = require('../utils/rideStore');
const { notifyRide, notifyPublic, notifyRemoved } = require('../utils/rideEvents');
const { MIN_RIDE_DISTANCE_KM, cumulativeKm, matchRideSegment } = require('../utils/routeMatcher');
const {
  ACTIVE_STATUSES,
  EXPIRY_BUFFER_MS,
  getDepartureTimeEpoch,
  rideWindow,
  windowsOverlap,
  isExpiredOffer,
  getRiderDetail,
  updateRiderDetail,
  seatsLeftBetween,
  refreshStatus,
  declineAllRequests,
  completeRide,
  toClientRide,
  viewRideFor,
  isRideMember,
  parseCoords,
} = require('../utils/rideHelpers');

// ── Environment-configurable constants ──────────────────────────────────────
const MAX_ROUTE_POINTS = parseInt(process.env.MAX_ROUTE_POINTS) || 500;
const MAX_FARE = parseInt(process.env.MAX_FARE) || 9999;
const DEFAULT_RADIUS = parseInt(process.env.SEARCH_RADIUS_DEFAULT_M) || 2000;
const SEARCH_TIME_WINDOW = parseInt(process.env.SEARCH_TIME_WINDOW_MS) || 60 * 60 * 1000;
const CHAT_MAX_LENGTH = parseInt(process.env.CHAT_MAX_LENGTH) || 1000;

const HOUR_MS = 60 * 60 * 1000;
const MAX_SEARCH_RADIUS_M = 5000;
const MAX_SEATS = { Bike: 1, Sedan: 4, SUV: 8 };
const MAX_SCHEDULE_AHEAD_MS = 7 * 24 * HOUR_MS;
const EARLIEST_START_MS = 2 * HOUR_MS; // before departure
const MAX_CHAT_MESSAGES = 500;

const isAdminEmail = (email) => {
  const admins = (process.env.ADMIN_EMAILS || '').split(',').map(e => e.trim().toLowerCase()).filter(Boolean);
  return !!email && admins.includes(email.toLowerCase());
};

/** The view of a ride (mongoose doc or plain object) the requesting user may see. */
const viewForReq = (req, ride, options) =>
  viewRideFor(toClientRide(ride, options), req.user.email, { isAdmin: isAdminEmail(req.user.email) });

const passengerParam = (req) => (req.params.passengerEmail || '').toLowerCase().trim();

const requireDriver = (req, ride) => {
  if (req.user.email !== ride.riderEmail) throw new HttpError(403, 'Only the ride driver can perform this action.');
};

const requireStarted = (ride) => {
  if (ride.status !== 'started') throw new HttpError(400, 'First start the ride');
};

// ── Search rides ─────────────────────────────────────────────────────────────
exports.searchRides = handle('searchRides', async (req, res) => {
  const { vehicle, date } = req.query;
  const pickup = parseCoords(req.query.lat, req.query.lng);
  const drop = parseCoords(req.query.destLat, req.query.destLng);
  if (!pickup || !drop) throw new HttpError(400, 'Missing coordinates for precise matching');

  const radius = Math.min(MAX_SEARCH_RADIUS_M, Math.max(100, parseInt(req.query.radius) || DEFAULT_RADIUS));
  const seats = Math.min(8, Math.max(1, parseInt(req.query.seats) || 1));
  const wantedAt = parseInt(req.query.searchTimeEpoch) || null;
  const now = Date.now();
  const me = req.user.email;

  const query = {
    status: { $in: ['available', 'accepted'] },
    riderEmail: { $ne: me },
    passengers: { $ne: me },
    requests: { $ne: me },
    declined: { $ne: me },
    kicked: { $ne: me },
  };
  if (Object.hasOwn(MAX_SEATS, vehicle)) query.vehicleType = vehicle;

  if (wantedAt) {
    // A chosen time matches rides around it, also just past midnight.
    const from = Math.max(now, wantedAt - SEARCH_TIME_WINDOW + EXPIRY_BUFFER_MS);
    query.expiresAt = { $gte: from, $lte: wantedAt + SEARCH_TIME_WINDOW + EXPIRY_BUFFER_MS };
  } else {
    query.expiresAt = { $gt: now };
    if (typeof date === 'string' && /^\d{1,2}\/\d{1,2}\/\d{4}$/.test(date)) {
      // "Now" means today, or leaving soon even if that is after midnight.
      query.$or = [
        { departureTime: { $regex: `^${date} ` } },
        { expiresAt: { $lte: now + 2 * HOUR_MS + EXPIRY_BUFFER_MS } },
      ];
    }
  }

  const rides = await Ride.find(query, { chatMessages: 0 }).sort({ expiresAt: 1 }).limit(1000).lean();

  const results = [];
  for (const ride of rides) {
    const match = matchRideSegment(ride, pickup, drop, radius);
    if (!match) continue;
    const seatsLeft = seatsLeftBetween(ride, match.startIndex, match.endIndex);
    if (seatsLeft < seats) continue;

    // The toJSON transform doesn't run on lean objects, so decode the keys here.
    ride.riderDetails = Object.fromEntries(
      Object.entries(ride.riderDetails || {}).map(([key, value]) => [keyToEmail(key), value]),
    );
    results.push({
      ...viewForReq(req, ride),
      computedFare: match.fare,
      computedDistance: match.distanceKm,
      computedSeatsLeft: seatsLeft,
      startIndex: match.startIndex,
      endIndex: match.endIndex,
    });
  }
  res.status(200).json(results);
});

// ── My rides ─────────────────────────────────────────────────────────────────
// Only the caller's own rides, also for admins: the admin panel has its own list.
exports.getAllRides = handle('getAllRides', async (req, res) => {
  const me = req.user.email;
  const query = {
    $or: ['riderEmail', 'passengers', 'boardedPassengers', 'droppedPassengers', 'requests', 'declined', 'kicked', 'cancelledRequests']
      .map((field) => ({ [field]: me })),
  };
  const page = Math.max(1, parseInt(req.query.page) || 1);
  const limit = Math.min(200, Math.max(1, parseInt(req.query.limit) || 100));

  const [rides, total] = await Promise.all([
    Ride.find(query, { routePath: 0, chatMessages: 0 })
      .sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit),
    Ride.countDocuments(query),
  ]);

  res.status(200).json({
    rides: rides.map((r) => viewRideFor(toClientRide(r), me)),
    pagination: { page, limit, total, pages: Math.ceil(total / limit) },
  });
});

exports.getRideById = handle('getRideById', async (req, res) => {
  const ride = await Ride.findById(req.params.id, { routePath: 0 });
  if (!ride) throw new HttpError(404, 'Ride not found.');
  const me = req.user.email;
  const wasInvolved = ['kicked', 'declined', 'cancelledRequests'].some((list) => ride[list].includes(me));
  if (!isAdminEmail(me) && !isRideMember(ride, me) && !wasInvolved) {
    throw new HttpError(403, 'You are not part of this ride.');
  }
  res.status(200).json(viewForReq(req, ride, { withChat: true }));
});

// ── Create ride — join driver into room ──────────────────────────────────────
/** Cap route points to keep documents small, always keeping both ends. */
function downsample(points, max) {
  if (points.length <= max) return points;
  const step = (points.length - 1) / (max - 1);
  return Array.from({ length: max }, (_, i) => points[Math.round(i * step)]);
}

exports.createRide = handle('createRide', async (req, res) => {
  const data = req.body;
  const me = req.user.email;

  // Build the ride field by field. The client must not be able to set anything
  // else, such as the status, passengers, payments or chat.
  if (!Array.isArray(data.routePath) || data.routePath.length < 2) throw new HttpError(400, 'Invalid routePath.');
  const fullPath = data.routePath.map((p) => parseCoords(p?.lat, p?.lng));
  if (!fullPath.every(Boolean)) throw new HttpError(400, 'routePath contains one or more invalid coordinates.');
  const routePath = downsample(fullPath, MAX_ROUTE_POINTS);

  const pickup = parseCoords(data.pickupLat, data.pickupLng);
  const drop = parseCoords(data.destLat, data.destLng);
  if (!pickup || !drop) throw new HttpError(400, 'Invalid coordinates.');

  const pickupLocation = cleanText(data.pickupLocation);
  const destination = cleanText(data.destination);
  const departureTime = cleanText(data.departureTime, 60);
  if (!pickupLocation || !destination) throw new HttpError(400, 'Pickup and destination are required.');
  if (!/^\d{1,2}\/\d{1,2}\/\d{4} at \S/.test(departureTime)) throw new HttpError(400, 'Invalid departure time.');

  const { vehicleType, routePreference } = data;
  if (!Object.hasOwn(MAX_SEATS, vehicleType)) throw new HttpError(400, 'Invalid vehicle type.');
  if (!['flexible', 'shared_start', 'nonstop'].includes(routePreference)) throw new HttpError(400, 'Invalid route preference.');

  const totalSeats = Number(data.totalSeats);
  if (!Number.isInteger(totalSeats) || totalSeats < 1 || totalSeats > MAX_SEATS[vehicleType]) {
    throw new HttpError(400, `Seats must be between 1 and ${MAX_SEATS[vehicleType]} for a ${vehicleType}.`);
  }

  const fare = parseInt(data.fare);
  if (isNaN(fare) || fare < 1 || fare > MAX_FARE) throw new HttpError(400, `Fare must be between ₹1 and ₹${MAX_FARE}.`);

  // The road is never shorter than the drawn line and rarely much longer, so
  // ignore a client distance that can't be right.
  const lineKm = cumulativeKm(fullPath).at(-1);
  const claimedKm = Number(data.totalDistance);
  const totalDistance = claimedKm >= lineKm * 0.9 && claimedKm <= lineKm * 2 + 1 ? claimedKm : lineKm;
  if (totalDistance < MIN_RIDE_DISTANCE_KM) throw new HttpError(400, `Ride must be at least ${MIN_RIDE_DISTANCE_KM} km long.`);

  const now = Date.now();
  const requestedDeparture = Number.isFinite(data.departureEpoch) ? data.departureEpoch : now;
  if (requestedDeparture > now + MAX_SCHEDULE_AHEAD_MS + HOUR_MS) {
    throw new HttpError(400, 'Rides can be scheduled up to 7 days ahead.');
  }
  const departure = Math.max(requestedDeparture, now); // Can't depart in the past
  const expiresAt = departure + EXPIRY_BUFFER_MS;

  // Also stops a double post when the first request timed out on the phone.
  if (await findClashingRide(me, rideWindow({ status: 'available', expiresAt, totalDistance }))) {
    throw new HttpError(409, 'You already have a ride around this time.', 'RIDE_CLASH');
  }

  const ride = await Ride.create({
    riderEmail: me,
    riderName: req.user.name,
    driverVerificationStatus: req.user.verificationStatus,
    pickupLocation, pickupLat: pickup.lat, pickupLng: pickup.lng,
    destination, destLat: drop.lat, destLng: drop.lng,
    pickupCoords: { type: 'Point', coordinates: [pickup.lng, pickup.lat] },
    departureTime, expiresAt, fare, vehicleType, totalSeats,
    availableSeats: totalSeats,
    routePath, totalDistance, routePreference,
  });

  const rideId = ride._id.toString();
  req.joinUserToRide(me, rideId);
  // People looking at search results refresh them; no ride details are sent.
  req.emitRidePublic(rideId, 'ride_created', { rideId });
  res.status(201).json({ success: true, ride: toClientRide(ride) });
});

// ── Cancel ride ──────────────────────────────────────────────────────────────
exports.cancelRide = handle('cancelRide', async (req, res) => {
  const isAdmin = isAdminEmail(req.user.email);
  let requesters = [];
  const ride = await mutateRide(req.params.id, (r) => {
    if (req.user.email !== r.riderEmail && !isAdmin) throw new HttpError(403, 'Only the ride driver can cancel this ride.');
    if (['completed', 'cancelled'].includes(r.status)) throw new HttpError(400, `Ride is already ${r.status}.`);
    if (r.status === 'started' && !isAdmin) throw new HttpError(400, 'This ride has started. End it instead.');
    requesters = declineAllRequests(r);
    r.status = 'cancelled';
  });
  notifyRemoved(req, requesters, 'ride_cancelled', ride);
  notifyRide(req, 'ride_cancelled', ride);
  notifyPublic(req, 'ride_cancelled', ride);
  res.status(200).json({ success: true });
});

// ── Wipe all — global broadcast (admin only) ────────────────────────────────
exports.deleteAllRides = handle('deleteAllRides', async (req, res) => {
  await Ride.deleteMany({});
  logger.warn('All rides were wiped by an admin.');
  req.io.emit('all_rides_wiped', { success: true });
  res.status(200).json({ success: true });
});

// ── Request a ride ───────────────────────────────────────────────────────────
exports.requestRide = handle('requestRide', async (req, res) => {
  const me = req.user.email;
  const { body } = req;
  const seats = Number(body.seats);
  if (!Number.isInteger(seats) || seats < 1 || seats > 8) throw new HttpError(400, 'Seats must be an integer between 1 and 8.');
  const pickup = parseCoords(body.pickupLat, body.pickupLng);
  const drop = parseCoords(body.destLat, body.destLng);
  if (!pickup || !drop) throw new HttpError(400, 'Choose a valid pickup and destination.');

  const ride = await mutateRide(req.params.id, async (r) => {
    if (r.riderEmail === me) throw new HttpError(400, 'You cannot request your own ride.');
    if (r.requests.includes(me) || r.passengers.includes(me)) throw new HttpError(400, 'You have already requested or joined this ride.');
    if (r.declined.includes(me)) throw new HttpError(400, 'You were already declined for this ride.');
    if (r.kicked.includes(me)) throw new HttpError(400, 'You were removed from this ride.');
    if (['started', 'completed', 'cancelled'].includes(r.status)) throw new HttpError(400, `This ride is already ${r.status}.`);
    if (r.expiresAt && r.expiresAt < Date.now()) throw new HttpError(400, 'This ride has expired.');

    // Route span, distance and fare come from the map, never from the client.
    const match = matchRideSegment(r, pickup, drop, MAX_SEARCH_RADIUS_M);
    if (!match) throw new HttpError(400, 'Your pickup or drop is too far from this route.');
    if (seatsLeftBetween(r, match.startIndex, match.endIndex) < seats) {
      throw new HttpError(400, 'Not enough seats left on this part of the route.');
    }
    if (await findClashingRide(me, rideWindow(r), r._id)) {
      throw new HttpError(409, 'You already have a ride around this time.', 'RIDE_CLASH');
    }

    r.requests.push(me);
    // Asking again after withdrawing: it is no longer a cancelled request.
    r.cancelledRequests = r.cancelledRequests.filter((e) => e !== me);
    r.riderDetails.set(emailToKey(me), {
      pickupLat: pickup.lat, pickupLng: pickup.lng, destLat: drop.lat, destLng: drop.lng,
      pickupLocation: cleanText(body.pickupLocation), destination: cleanText(body.destination),
      fare: match.fare, distance: match.distanceKm, seats,
      startIndex: match.startIndex, endIndex: match.endIndex,
      paid: false, riderName: req.user.name, verificationStatus: req.user.verificationStatus,
    });
  });

  req.joinUserToRide(me, ride._id.toString());
  notifyRide(req, 'new_ride_request', ride);
  res.status(200).json({ success: true });
});

// ── Accept a rider ───────────────────────────────────────────────────────────
exports.acceptRider = handle('acceptRider', async (req, res) => {
  const passenger = passengerParam(req);
  let noLongerFit = [];

  const ride = await mutateRide(req.params.id, async (r) => {
    requireDriver(req, r);
    if (r.passengers.includes(passenger)) throw new HttpError(400, 'Already accepted');
    if (!['available', 'accepted', 'full'].includes(r.status)) throw new HttpError(400, `This ride is already ${r.status}.`);
    if (!r.requests.includes(passenger)) throw new HttpError(400, 'Request not found');
    if (isExpiredOffer(r)) throw new HttpError(400, 'This ride has expired.');

    const detail = getRiderDetail(r, passenger);
    if (!detail) throw new HttpError(400, 'Rider details not found');
    const fits = (d) => seatsLeftBetween(r, d.startIndex, d.endIndex) >= d.seats;
    if (!fits(detail)) throw new HttpError(400, 'Not enough capacity');
    if (await findClashingRide(passenger, rideWindow(r), r._id)) {
      throw new HttpError(409, 'This rider already joined another ride at this time.', 'RIDE_CLASH');
    }

    r.requests = r.requests.filter((e) => e !== passenger);
    r.passengers.push(passenger);

    // Decline requests that no longer fit now that these seats are taken.
    noLongerFit = r.requests.filter((e) => {
      const d = getRiderDetail(r, e);
      return d && !fits(d);
    });
    r.requests = r.requests.filter((e) => !noLongerFit.includes(e));
    r.declined.push(...noLongerFit);
    refreshStatus(r);
  });

  // They may have reconnected since asking, which drops room membership.
  req.joinUserToRide(passenger, ride._id.toString());
  notifyRemoved(req, noLongerFit, 'ride_cancelled', ride);
  notifyRide(req, 'ride_accepted', ride);
  notifyPublic(req, 'ride_updated', ride);
  await withdrawClashingRequests(req, passenger, ride);
  res.status(200).json(viewForReq(req, ride));
});

/** Once a rider has a seat, withdraw their requests for other rides at that time. */
async function withdrawClashingRequests(req, email, acceptedRide) {
  const window = rideWindow(acceptedRide);
  const others = await Ride.find({ requests: email, _id: { $ne: acceptedRide._id } },
    'status expiresAt departureTime startedAt totalDistance').lean();
  for (const other of others.filter((o) => windowsOverlap(rideWindow(o), window))) {
    try {
      const updated = await mutateRide(other._id, (r) => withdrawRequest(r, email));
      notifyRemoved(req, [email], 'ride_cancelled', updated);
      notifyRide(req, 'ride_updated', updated);
    } catch (err) {
      if (!(err instanceof HttpError)) throw err; // someone else already dealt with it
    }
  }
}

function withdrawRequest(ride, email) {
  if (!ride.requests.includes(email)) throw new HttpError(400, 'User is not in the pending requests.');
  ride.requests = ride.requests.filter((e) => e !== email);
  // Kept so it shows in the rider's own history.
  if (!ride.cancelledRequests.includes(email)) ride.cancelledRequests.push(email);
}

// ── Decline (driver) or withdraw (rider) a request ───────────────────────────
exports.declineRider = handle('declineRider', async (req, res) => {
  const passenger = passengerParam(req);
  const ride = await mutateRide(req.params.id, (r) => {
    const isDriver = req.user.email === r.riderEmail;
    if (!isDriver && req.user.email !== passenger) {
      throw new HttpError(403, 'Only the driver or the requester can perform this action.');
    }
    if (r.passengers.includes(passenger)) throw new HttpError(400, 'This request was already accepted.');
    if (r.declined.includes(passenger)) throw new HttpError(400, 'User has already been declined.');
    if (!isDriver) return withdrawRequest(r, passenger);
    if (!r.requests.includes(passenger)) throw new HttpError(400, 'User is not in the pending requests.');
    r.requests = r.requests.filter((e) => e !== passenger);
    r.declined.push(passenger);
  });
  notifyRemoved(req, [passenger], 'ride_cancelled', ride);
  notifyRide(req, 'ride_updated', ride);
  notifyPublic(req, 'ride_updated', ride);
  res.status(200).json(viewForReq(req, ride));
});

// ── Kick passenger ───────────────────────────────────────────────────────────
exports.kickPassenger = handle('kickPassenger', async (req, res) => {
  const passenger = passengerParam(req);
  const ride = await mutateRide(req.params.id, (r) => {
    requireDriver(req, r);
    if (r.riderEmail === passenger) throw new HttpError(400, 'Driver cannot kick themselves.');
    if (!ACTIVE_STATUSES.includes(r.status)) throw new HttpError(400, `This ride is already ${r.status}.`);
    if (r.kicked.includes(passenger)) throw new HttpError(400, 'User has already been kicked.');
    if (!r.passengers.includes(passenger) && !r.requests.includes(passenger)) {
      throw new HttpError(400, 'User is not a passenger or requester on this ride.');
    }
    for (const list of ['passengers', 'requests', 'boardedPassengers', 'arrivedAt']) {
      r[list] = r[list].filter((e) => e !== passenger);
    }
    r.kicked.push(passenger);
    updateRiderDetail(r, passenger, { kickedAt: new Date() });
    refreshStatus(r);
  });
  const extra = { kickedUser: passenger };
  notifyRemoved(req, [passenger], 'passenger_kicked', ride, extra);
  notifyRide(req, 'passenger_kicked', ride, extra);
  notifyPublic(req, 'ride_updated', ride);
  res.status(200).json(viewForReq(req, ride));
});

// ── Driver arrived ───────────────────────────────────────────────────────────
/** Nonstop and shared-start riders all board where the ride starts. */
function markEveryoneArrived(ride) {
  for (const email of ride.passengers) {
    if (!ride.arrivedAt.includes(email) && !ride.boardedPassengers.includes(email)) ride.arrivedAt.push(email);
  }
}

const seatsInCar = (ride) =>
  ride.boardedPassengers.reduce((sum, email) => sum + (getRiderDetail(ride, email)?.seats || 1), 0);

exports.driverArrived = handle('driverArrived', async (req, res) => {
  const passenger = passengerParam(req);
  const ride = await mutateRide(req.params.id, (r) => {
    requireDriver(req, r);
    requireStarted(r);
    if (r.routePreference !== 'flexible') return markEveryoneArrived(r);
    if (r.droppedPassengers.includes(passenger)) throw new HttpError(400, 'Passenger has already been dropped off.');
    if (!r.passengers.includes(passenger)) throw new HttpError(400, 'User is not an accepted passenger on this ride.');
    if (r.boardedPassengers.includes(passenger)) throw new HttpError(400, 'Passenger is already boarded.');
    if (r.arrivedAt.includes(passenger)) throw new HttpError(400, 'Already marked as arrived.');
    if (seatsInCar(r) + (getRiderDetail(r, passenger)?.seats || 1) > r.totalSeats) {
      throw new HttpError(400, 'Car capacity reached');
    }
    r.arrivedAt.push(passenger);
  });
  notifyRide(req, 'driver_arrived', ride, { riderName: passenger });
  res.status(200).json(viewForReq(req, ride));
});

// ── Board passenger ──────────────────────────────────────────────────────────
// The rider confirms they are in the car, or the driver does it for them.
exports.boardPassenger = handle('boardPassenger', async (req, res) => {
  const passenger = passengerParam(req);
  const ride = await mutateRide(req.params.id, (r) => {
    const isDriver = req.user.email === r.riderEmail;
    if (!isDriver && req.user.email !== passenger) throw new HttpError(403, 'You can only board yourself.');
    if (r.status !== 'started') throw new HttpError(400, 'The ride has not started yet.');
    if (r.boardedPassengers.includes(passenger)) throw new HttpError(400, 'Passenger is already boarded.');
    if (!r.passengers.includes(passenger)) throw new HttpError(400, 'Passenger must be accepted before boarding.');
    if (!isDriver && !r.arrivedAt.includes(passenger)) throw new HttpError(400, 'Wait for the driver to arrive.');
    if (seatsInCar(r) + (getRiderDetail(r, passenger)?.seats || 1) > r.totalSeats) {
      throw new HttpError(400, 'Physical car is full!');
    }
    r.boardedPassengers.push(passenger);
    r.arrivedAt = r.arrivedAt.filter((e) => e !== passenger);
    updateRiderDetail(r, passenger, { boardedAt: new Date() });
  });
  notifyRide(req, 'passenger_boarded', ride, { riderName: passenger });
  res.status(200).json(viewForReq(req, ride));
});

// ── Drop-off passenger ───────────────────────────────────────────────────────
exports.dropOffPassenger = handle('dropOffPassenger', async (req, res) => {
  const passenger = passengerParam(req);
  const ride = await mutateRide(req.params.id, (r) => {
    requireDriver(req, r);
    requireStarted(r);
    if (r.droppedPassengers.includes(passenger)) throw new HttpError(400, 'Passenger has already been dropped off.');
    if (!r.boardedPassengers.includes(passenger)) throw new HttpError(400, 'Passenger is not currently boarded.');
    r.boardedPassengers = r.boardedPassengers.filter((e) => e !== passenger);
    r.passengers = r.passengers.filter((e) => e !== passenger);
    r.droppedPassengers.push(passenger);
    updateRiderDetail(r, passenger, { droppedAt: new Date() });
  });
  // `fare` is what this rider owes: the price per seat times the seats booked.
  const detail = getRiderDetail(ride, passenger);
  notifyRide(req, 'passenger_dropped', ride, {
    riderName: passenger,
    fare: (detail?.fare || 0) * (detail?.seats || 1),
  });
  req.removeUserFromRide(passenger, ride._id.toString());
  res.status(200).json(viewForReq(req, ride));
});

// ── Passenger pays ───────────────────────────────────────────────────────────
exports.passengerPays = handle('passengerPays', async (req, res) => {
  const passenger = passengerParam(req);
  if (req.user.email !== passenger) throw new HttpError(403, 'You can only mark yourself as paid.');
  const ride = await mutateRide(req.params.id, (r) => {
    const detail = getRiderDetail(r, passenger);
    if (!detail || ![...r.boardedPassengers, ...r.droppedPassengers].includes(passenger)) {
      throw new HttpError(400, 'Only passengers who took this ride can pay for it.');
    }
    if (detail.paid) throw new HttpError(400, 'Passenger has already paid.');
    updateRiderDetail(r, passenger, { paid: true });
    if (!r.paidPassengers.includes(passenger)) r.paidPassengers.push(passenger);
  });
  notifyRide(req, 'passenger_paid', ride, { riderName: passenger });
  res.status(200).json(viewForReq(req, ride));
});

// ── Start ride ───────────────────────────────────────────────────────────────
exports.startRide = handle('startRide', async (req, res) => {
  let requesters = [];
  const ride = await mutateRide(req.params.id, async (r) => {
    requireDriver(req, r);
    if (['started', 'completed', 'cancelled'].includes(r.status)) {
      throw new HttpError(400, `Cannot start a ride that is already ${r.status}.`);
    }
    if (r.passengers.length === 0) throw new HttpError(400, 'Accept at least one passenger before starting.');
    const departure = getDepartureTimeEpoch(r);
    if (departure && departure - Date.now() > EARLIEST_START_MS) {
      throw new HttpError(400, 'Too early. You can start up to 2 hours before departure.');
    }
    if (await Ride.exists({ riderEmail: r.riderEmail, status: 'started', _id: { $ne: r._id } })) {
      throw new HttpError(409, 'Finish your current ride before starting another.');
    }
    requesters = declineAllRequests(r);
    r.status = 'started';
    r.startedAt = new Date();
    if (r.routePreference !== 'flexible') markEveryoneArrived(r);
  });
  notifyRemoved(req, requesters, 'ride_cancelled', ride);
  notifyRide(req, 'ride_started', ride);
  notifyPublic(req, 'ride_started', ride);
  res.status(200).json(viewForReq(req, ride));
});

// ── End ride ─────────────────────────────────────────────────────────────────
exports.endRide = handle('endRide', async (req, res) => {
  const force = req.query.force === 'true';
  let noShows = [];
  const ride = await mutateRide(req.params.id, (r) => {
    requireDriver(req, r);
    if (r.status !== 'started') throw new HttpError(400, 'Cannot end a ride that has not started.');
    noShows = r.passengers.filter((e) => !r.boardedPassengers.includes(e));
    if (!force) {
      if (noShows.length > 0) throw new HttpError(400, 'Some passengers have not boarded. Remove them to end the trip.');
      if (r.routePreference === 'flexible' && r.boardedPassengers.length > 0) {
        throw new HttpError(400, 'Passengers are still in the car. Drop them off first.');
      }
    }
    completeRide(r);
  });

  const unpaidPassengers = ride.droppedPassengers.filter((e) => getRiderDetail(ride, e)?.paid === false);
  if (unpaidPassengers.length > 0) logger.info(`Ride ${ride._id} ended with ${unpaidPassengers.length} unpaid passenger(s).`);

  for (const email of noShows) notifyRemoved(req, [email], 'passenger_kicked', ride, { kickedUser: email });
  notifyRide(req, 'ride_ended', ride);
  notifyPublic(req, 'ride_ended', ride);
  res.status(200).json(viewForReq(req, ride));
});

// ── Chat ─────────────────────────────────────────────────────────────────────
/** The apps show messages as plain text. Tags are removed anyway; characters such as & and < stay readable. */
function cleanMessage(value, maxLength) {
  if (typeof value !== 'string') return '';
  let text = value;
  let previous;
  do {
    previous = text;
    text = text.replace(/<\/?[a-z][^<>]*>/gi, '');
  } while (text !== previous); // removing one tag can reveal another
  return text.trim().slice(0, maxLength);
}

exports.sendChatMessage = handle('sendChatMessage', async (req, res) => {
  const me = req.user.email;
  const text = cleanMessage(req.body.text, CHAT_MAX_LENGTH + 1);
  if (!text) throw new HttpError(400, 'Text is required.');
  if (text.length > CHAT_MAX_LENGTH) throw new HttpError(400, `Message too long. Max ${CHAT_MAX_LENGTH} characters.`);

  const ride = await Ride.findById(req.params.id, 'riderEmail passengers boardedPassengers status').lean();
  if (!ride) throw new HttpError(404, 'Ride not found');
  if (['completed', 'cancelled'].includes(ride.status)) throw new HttpError(400, `Cannot chat on a ${ride.status} ride.`);
  const participants = [ride.riderEmail, ...(ride.passengers || []), ...(ride.boardedPassengers || [])];
  if (!participants.includes(me)) throw new HttpError(403, 'Only ride participants can send messages.');

  const quoted = cleanMessage(req.body.replyTo?.text, 300);
  const message = {
    sender: req.user.name,
    senderEmail: me,
    text,
    timestamp: new Date().toISOString(),
    ...(quoted && { replyTo: { sender: cleanMessage(req.body.replyTo.sender, 200), text: quoted } }),
  };
  // One atomic push, so messages sent at the same moment can't overwrite each
  // other. Old messages roll off instead of blocking the chat at the limit.
  await Ride.updateOne(
    { _id: ride._id },
    { $push: { chatMessages: { $each: [message], $slice: -MAX_CHAT_MESSAGES } } },
  );

  const payload = { rideId: req.params.id, ...message };
  for (const email of new Set(participants)) req.emitToUser(email, 'receive_message', payload);
  res.status(200).json({ success: true, message: payload });
});

// ── Driver stats ─────────────────────────────────────────────────────────────
exports.getDriverStats = handle('getDriverStats', async (req, res) => {
  const [stats] = await Ride.aggregate([
    { $match: { riderEmail: req.user.email, status: 'completed' } },
    {
      $group: {
        _id: null,
        totalRides: { $sum: 1 },
        totalDistanceKm: { $sum: '$totalDistance' },
        totalDurationMs: {
          $sum: {
            $cond: [
              { $and: [{ $gt: ['$startedAt', null] }, { $gt: ['$completedAt', null] }] },
              { $subtract: ['$completedAt', '$startedAt'] },
              0
            ]
          }
        }
      }
    }
  ]);
  res.json({
    totalRides: stats?.totalRides || 0,
    totalDistanceKm: Math.round(stats?.totalDistanceKm || 0),
    totalOnlineTimeMins: Math.floor((stats?.totalDurationMs || 0) / 60000),
  });
});
