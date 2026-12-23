const { toClientRide } = require('./rideHelpers');

// `bus` is anything with the emit helpers from config/socket.js: an Express
// request, or the object initSocket() returns.

const idOf = (ride) => ride._id.toString();

/** Everyone a change to this ride matters to. */
const participantsOf = (ride) => [
  ride.riderEmail, ...ride.passengers, ...ride.boardedPassengers, ...ride.droppedPassengers, ...ride.requests,
];

/** Tell everyone on the ride about a change, each with their own view of it. */
function notifyRide(bus, event, ride, extra = {}) {
  bus.emitRideEvent(idOf(ride), event, { rideId: idOf(ride), ...extra, ride: toClientRide(ride) }, participantsOf(ride));
}

/** Update people who are browsing search results. */
function notifyPublic(bus, event, ride) {
  bus.emitRidePublic(idOf(ride), event, { rideId: idOf(ride), ride: toClientRide(ride) });
}

/** Tell people they are no longer on a ride and stop sending them its updates. */
function notifyRemoved(bus, emails, event, ride, extra = {}) {
  for (const email of emails) {
    bus.removeUserFromRide(email, idOf(ride));
    bus.emitToUser(email, event, { rideId: idOf(ride), ...extra, ride: toClientRide(ride) });
  }
}

module.exports = { notifyRide, notifyPublic, notifyRemoved };
