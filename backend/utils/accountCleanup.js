const Ride = require('../models/ride');
const { emailToKey } = require('./emailKey');
const { HttpError } = require('./httpError');
const { mutateRide } = require('./rideStore');
const { notifyRide, notifyPublic, notifyRemoved } = require('./rideEvents');
const { ACTIVE_STATUSES, declineAllRequests, refreshStatus } = require('./rideHelpers');

/** Run `change` on each ride; skip rides that someone else changed or removed meanwhile. */
async function forEachRide(query, change) {
  for (const { _id } of await Ride.find(query, '_id').lean()) {
    try {
      await change(_id);
    } catch (err) {
      if (!(err instanceof HttpError)) throw err;
    }
  }
}

/**
 * Take someone who is leaving (deleted or banned) out of every active ride:
 * their own offers are cancelled, their seats and requests are freed, and
 * everyone affected is told. Then their open connections are closed.
 */
async function removeUserFromAllRides(bus, email) {
  await forEachRide({ riderEmail: email, status: { $in: ACTIVE_STATUSES } }, async (id) => {
    let requesters = [];
    const ride = await mutateRide(id, (r) => {
      if (!ACTIVE_STATUSES.includes(r.status)) throw new HttpError(400, 'Already finished');
      requesters = declineAllRequests(r);
      r.status = 'cancelled';
    });
    notifyRemoved(bus, requesters, 'ride_cancelled', ride);
    notifyRide(bus, 'ride_cancelled', ride, { adminCancelled: true, reason: 'driver_account_deleted' });
    notifyPublic(bus, 'ride_cancelled', ride);
  });

  await forEachRide({ status: { $in: ACTIVE_STATUSES }, $or: [{ passengers: email }, { requests: email }] }, async (id) => {
    const ride = await mutateRide(id, (r) => {
      // Someone already in the car still has to be dropped off by the driver.
      if (r.boardedPassengers.includes(email)) throw new HttpError(400, 'Already on board');
      for (const list of ['passengers', 'requests', 'arrivedAt']) r[list] = r[list].filter((e) => e !== email);
      if (!r.cancelledRequests.includes(email)) r.cancelledRequests.push(email);
      refreshStatus(r);
    });
    notifyRide(bus, 'ride_updated', ride);
    notifyPublic(bus, 'ride_updated', ride);
  });

  bus.disconnectUser(email);
}

/** Copy a changed name or verification status onto the rides that show it. */
async function updateUserInRides(email, { name, verificationStatus }) {
  // Without timestamps, so finished rides are not kept longer than 30 days.
  const options = { timestamps: false };
  const detail = `riderDetails.${emailToKey(email)}`;
  const driver = {};
  const rider = {};
  if (name) {
    driver.riderName = name;
    rider[`${detail}.riderName`] = name;
  }
  if (verificationStatus) {
    driver.driverVerificationStatus = verificationStatus;
    rider[`${detail}.verificationStatus`] = verificationStatus;
  }
  await Ride.updateMany({ riderEmail: email }, { $set: driver }, options);
  await Ride.updateMany({ [detail]: { $exists: true } }, { $set: rider }, options);
  if (name) {
    await Ride.updateMany(
      { 'chatMessages.senderEmail': email },
      { $set: { 'chatMessages.$[mine].sender': name } },
      { ...options, arrayFilters: [{ 'mine.senderEmail': email }] },
    );
  }
}

module.exports = { removeUserFromAllRides, updateUserInRides };
