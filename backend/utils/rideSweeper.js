const logger = require('./logger');
const Ride = require('../models/ride');
const { HttpError } = require('./httpError');
const { mutateRide } = require('./rideStore');
const { notifyRide, notifyPublic, notifyRemoved } = require('./rideEvents');
const { EXPIRY_BUFFER_MS, estimatedDurationMs, declineAllRequests, completeRide } = require('./rideHelpers');

const HOUR_MS = 60 * 60 * 1000;
const NOT_STARTED_GRACE_MS = 3 * HOUR_MS; // after departure
const STUCK_GRACE_MS = 6 * HOUR_MS; // on top of the estimated driving time

/**
 * Close rides that were forgotten, so nobody is stuck in them:
 * - never started: cancelled three hours after departure
 * - started but never ended: finished if anyone travelled, otherwise cancelled.
 *   Long trips get longer before they count as forgotten.
 */
async function sweepRides(bus, now = Date.now()) {
  const candidates = await Ride.find({
    $or: [
      {
        status: { $in: ['available', 'accepted', 'full'] },
        'passengers.0': { $exists: true },
        expiresAt: { $lt: now - NOT_STARTED_GRACE_MS + EXPIRY_BUFFER_MS },
      },
      { status: 'started', startedAt: { $lt: new Date(now - STUCK_GRACE_MS) } },
    ],
  }, 'status startedAt totalDistance').lean();

  let closed = 0;
  for (const { _id, status, startedAt, totalDistance } of candidates) {
    if (status === 'started' && now - startedAt.getTime() < STUCK_GRACE_MS + estimatedDurationMs(totalDistance)) continue;
    try {
      let requesters = [];
      const ride = await mutateRide(_id, (r) => {
        if (r.status !== status) throw new HttpError(409, 'Changed meanwhile');
        requesters = declineAllRequests(r);
        const travelled = r.boardedPassengers.length + r.droppedPassengers.length > 0;
        if (status === 'started' && travelled) completeRide(r, new Date(now));
        else r.status = 'cancelled';
      });
      const event = ride.status === 'completed' ? 'ride_ended' : 'ride_cancelled';
      notifyRemoved(bus, requesters, 'ride_cancelled', ride);
      notifyRide(bus, event, ride);
      notifyPublic(bus, event, ride);
      closed++;
    } catch (err) {
      if (!(err instanceof HttpError)) throw err;
    }
  }
  if (closed > 0) logger.warn(`[RideSweeper] Closed ${closed} forgotten ride(s).`);
  return closed;
}

module.exports = { sweepRides };
