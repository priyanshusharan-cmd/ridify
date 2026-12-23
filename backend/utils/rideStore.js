const Ride = require('../models/ride');
const { HttpError } = require('./httpError');
const { ACTIVE_STATUSES, rideWindow, windowsOverlap, isExpiredOffer } = require('./rideHelpers');

const MAX_ATTEMPTS = 6;

/**
 * Load a ride, let `mutate` change it, and save it only if nobody else changed
 * it in between. When someone did, start again from the fresh copy, so every
 * check inside `mutate` always runs against current data (no double-booked
 * seats, no lost updates). Throw an HttpError inside `mutate` to abort.
 */
async function mutateRide(id, mutate) {
  for (let attempt = 0; attempt < MAX_ATTEMPTS; attempt++) {
    const ride = await Ride.findById(id);
    if (!ride) throw new HttpError(404, 'Ride not found');
    await mutate(ride);

    const version = ride.optimisticLock || 0;
    // `null` also matches rides saved before the lock field existed.
    ride.$where = { optimisticLock: { $in: version === 0 ? [0, null] : [version] } };
    ride.optimisticLock = version + 1;
    try {
      await ride.save();
      return ride;
    } catch (err) {
      if (!['DocumentNotFoundError', 'VersionError'].includes(err.name)) throw err;
    }
    await new Promise((r) => setTimeout(r, 20 + Math.random() * 80));
  }
  throw new HttpError(409, 'This ride just changed. Please try again.', 'OPTIMISTIC_LOCK_CONFLICT');
}

/** A ride this person already drives or has a seat in that clashes with `window`. */
async function findClashingRide(email, window, exceptId) {
  if (!window) return null;
  const rides = await Ride.find(
    {
      ...(exceptId && { _id: { $ne: exceptId } }),
      status: { $in: ACTIVE_STATUSES },
      $or: [{ riderEmail: email }, { passengers: email }],
    },
    'riderEmail passengers status expiresAt departureTime startedAt totalDistance',
  ).lean();
  return rides.find((r) => !isExpiredOffer(r) && windowsOverlap(rideWindow(r), window)) || null;
}

module.exports = { mutateRide, findClashingRide };
