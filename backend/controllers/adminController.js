const logger = require('../utils/logger');
const bcrypt = require('bcrypt');
const User = require('../models/user');
const Ride = require('../models/ride');
const { isValidEmail, isValidObjectId, MAX_FIELD_LENGTH } = require('../utils/validators');

const BCRYPT_ROUNDS = parseInt(process.env.BCRYPT_ROUNDS) || 12;

// ── List All Users (with search & pagination) ───────────────────────────────
const listUsers = async (req, res) => {
  try {
    const page = Math.max(1, parseInt(req.query.page) || 1);
    const limit = Math.min(50, Math.max(1, parseInt(req.query.limit) || 20));
    const skip = (page - 1) * limit;
    const search = req.query.search ? String(req.query.search).trim() : '';
    const sortField = req.query.sortBy === 'name' ? 'name' : 'createdAt';
    const sortOrder = req.query.order === 'asc' ? 1 : -1;

    let query = {};
    if (search) {
      // Escape regex special chars to prevent ReDoS
      const escaped = search.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
      if (escaped.length > MAX_FIELD_LENGTH) {
        return res.status(400).json({ error: 'Search query too long.' });
      }
      query = {
        $or: [
          { name: { $regex: escaped, $options: 'i' } },
          { email: { $regex: escaped, $options: 'i' } },
        ],
      };
    }
    
    if (req.query.verificationStatus) {
      query.verificationStatus = req.query.verificationStatus;
    }

    const [users, total] = await Promise.all([
      User.find(query, { password: 0, refreshTokens: 0 })
        .sort({ [sortField]: sortOrder })
        .skip(skip)
        .limit(limit)
        .lean(),
      User.countDocuments(query),
    ]);

    res.json({
      users,
      pagination: { page, limit, total, pages: Math.ceil(total / limit) },
    });
  } catch (err) {
    logger.error('Admin listUsers error:', err.message);
    res.status(500).json({ error: 'Server error fetching users.' });
  }
};

// ── Get Single User ─────────────────────────────────────────────────────────
const getUserById = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) {
      return res.status(400).json({ error: 'Invalid user ID format.' });
    }
    const user = await User.findById(req.params.id, { password: 0, refreshTokens: 0 }).lean();
    if (!user) return res.status(404).json({ error: 'User not found.' });

    // Fetch ride stats for this user
    const email = user.email;
    const [ridesAsDriver, ridesAsPassenger] = await Promise.all([
      Ride.countDocuments({ riderEmail: email }),
      Ride.countDocuments({ passengers: email }),
    ]);

    res.json({ user, stats: { ridesAsDriver, ridesAsPassenger } });
  } catch (err) {
    logger.error('Admin getUserById error:', err.message);
    res.status(500).json({ error: 'Server error fetching user.' });
  }
};

// ── Create User (no verification required) ──────────────────────────────────
const createUser = async (req, res) => {
  try {
    let { name, email, age, password } = req.body;

    if (!name || !email || !password) {
      return res.status(400).json({ error: 'Name, email, and password are required.' });
    }

    name = String(name).trim();
    email = String(email).trim().toLowerCase();
    password = String(password);
    age = age ? String(age).trim() : undefined;

    // Field length limits
    if (name.length > MAX_FIELD_LENGTH || email.length > MAX_FIELD_LENGTH || password.length > 200) {
      return res.status(400).json({ error: 'One or more fields exceed maximum length.' });
    }
    if (name.length === 0) {
      return res.status(400).json({ error: 'Name cannot be empty.' });
    }
    if (password.length < 8) {
      return res.status(400).json({ error: 'Password must be at least 8 characters.' });
    }
    if (age && age.length > 3) {
      return res.status(400).json({ error: 'Invalid age.' });
    }
    if (!isValidEmail(email)) {
      return res.status(400).json({ error: 'Invalid email format.' });
    }

    const existing = await User.findOne({ email });
    if (existing) {
      return res.status(409).json({ error: 'Email already registered.' });
    }

    const hashedPassword = await bcrypt.hash(password, BCRYPT_ROUNDS);
    const user = await User.create({ name, age, email, password: hashedPassword });

    // Return user without sensitive fields
    res.status(201).json({
      user: { id: user._id, name: user.name, age: user.age, email: user.email },
      message: 'User created successfully (no verification required).',
    });
  } catch (err) {
    logger.error('Admin createUser error:', err.message);
    res.status(500).json({ error: 'Server error creating user.' });
  }
};

// ── Update User ─────────────────────────────────────────────────────────────
const updateUser = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) {
      return res.status(400).json({ error: 'Invalid user ID format.' });
    }

    const { name, age, email } = req.body;
    const updateFields = {};

    if (name !== undefined) {
      const trimmed = String(name).trim();
      if (trimmed.length === 0 || trimmed.length > MAX_FIELD_LENGTH) {
        return res.status(400).json({ error: 'Invalid name.' });
      }
      updateFields.name = trimmed;
    }
    if (age !== undefined) {
      const trimmed = String(age).trim();
      if (trimmed.length > 3) {
        return res.status(400).json({ error: 'Invalid age.' });
      }
      updateFields.age = trimmed;
    }
    if (email !== undefined) {
      return res.status(400).json({ error: 'Email cannot be updated due to database cascade complexities.' });
    }

    if (Object.keys(updateFields).length === 0) {
      return res.status(400).json({ error: 'No fields to update.' });
    }

    const user = await User.findByIdAndUpdate(
      req.params.id,
      { $set: updateFields },
      { new: true, projection: { password: 0, refreshTokens: 0 } }
    );
    if (!user) return res.status(404).json({ error: 'User not found.' });

    // --- Cascade Name/Age to Rides ---
    if (updateFields.name || updateFields.age) {
      const Ride = require('../models/ride');
      const { emailToKey } = require('../utils/emailKey');
      const email = user.email;
      const emailKey = emailToKey(email);
      
      const rides = await Ride.find({
        $or: [
          { riderEmail: email },
          { passengers: email },
          { requests: email },
          { droppedPassengers: email },
          { declined: email },
          { kicked: email },
          { arrivedAt: email },
          { boardedPassengers: email }
        ]
      });

      for (const ride of rides) {
        let changed = false;
        
        // Update driver name
        if (ride.riderEmail === email && updateFields.name) {
          ride.riderName = updateFields.name;
          changed = true;
        }

        // Update passenger details
        let details = ride.riderDetails.get(emailKey);
        if (details) {
          if (updateFields.name) details.riderName = updateFields.name;
          ride.riderDetails.set(emailKey, details);
          changed = true;
        }
        
        // Fallback for legacy keys just in case
        let legacyKey = email.replaceAll('.', '_dot_');
        let detailsLegacy = ride.riderDetails.get(legacyKey);
        if (detailsLegacy) {
          if (updateFields.name) detailsLegacy.riderName = updateFields.name;
          ride.riderDetails.set(legacyKey, detailsLegacy);
          changed = true;
        }

        // Update chat messages
        if (updateFields.name) {
          for (const msg of ride.chatMessages) {
            if (msg.senderEmail === email) {
              msg.sender = updateFields.name;
              changed = true;
            }
          }
        }
        
        if (changed) {
          ride.markModified('riderDetails');
          ride.markModified('chatMessages');
          await ride.save();
        }
      }
    }

    res.json({ user, message: 'User updated successfully.' });
  } catch (err) {
    logger.error('Admin updateUser error:', err.message);
    res.status(500).json({ error: 'Server error updating user.' });
  }
};

// ── Delete Specific User ────────────────────────────────────────────────────
const deleteUserById = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) {
      return res.status(400).json({ error: 'Invalid user ID format.' });
    }

    const user = await User.findByIdAndDelete(req.params.id);
    if (!user) return res.status(404).json({ error: 'User not found.' });

    const email = user.email;

    // Cancel any active rides this user was driving
    const activeDriverRides = await Ride.find({
      riderEmail: email,
      status: { $in: ['available', 'accepted', 'full', 'started'] }
    });
    for (const ride of activeDriverRides) {
      ride.status = 'cancelled';
      const allParticipants = new Set([
        ...(ride.passengers || []),
        ...(ride.requests || []),
        ...(ride.boardedPassengers || [])
      ]);
      await ride.save();
      if (req.io) {
        req.emitRideEvent(ride._id.toString(), 'ride_cancelled', {
          rideId: ride._id.toString(), ride: ride.toJSON(), adminCancelled: true
        });
        req.emitRidePublic(ride._id.toString(), 'ride_cancelled', {
          rideId: ride._id.toString(), ride: ride.toJSON(), adminCancelled: true
        });
      }
      for (const p of allParticipants) {
        if (req.emitToUser) req.emitToUser(p, 'ride_cancelled', {
          rideId: ride._id.toString(),
          ride: ride.toJSON(),
          reason: 'driver_account_deleted'
        });
      }
    }

    // Remove this user from pending requests in other rides
    await Ride.updateMany(
      { requests: email },
      { $pull: { requests: email } }
    );

    res.json({ message: `User ${user.email} deleted successfully.` });
  } catch (err) {
    logger.error('Admin deleteUserById error:', err.message);
    res.status(500).json({ error: 'Server error deleting user.' });
  }
};

// ── Bulk Delete Users ───────────────────────────────────────────────────────
const bulkDeleteUsers = async (req, res) => {
  try {
    const { ids } = req.body;
    if (!Array.isArray(ids) || ids.length === 0) {
      return res.status(400).json({ error: 'Provide a non-empty array of user IDs.' });
    }
    if (ids.length > 100) {
      return res.status(400).json({ error: 'Cannot delete more than 100 users at once.' });
    }

    // Validate all IDs
    const validIds = ids.filter(id => isValidObjectId(id));
    if (validIds.length === 0) {
      return res.status(400).json({ error: 'No valid user IDs provided.' });
    }

    // Prevent admin from deleting themselves
    const adminUser = await User.findOne({ email: req.user.email });
    if (adminUser && validIds.includes(adminUser._id.toString())) {
      return res.status(400).json({ error: 'Cannot delete your own admin account via bulk delete.' });
    }

    const result = await User.deleteMany({ _id: { $in: validIds } });
    res.json({ message: `${result.deletedCount} user(s) deleted.`, deletedCount: result.deletedCount });
  } catch (err) {
    logger.error('Admin bulkDeleteUsers error:', err.message);
    res.status(500).json({ error: 'Server error during bulk delete.' });
  }
};

// ── List All Rides (with filters & pagination) ──────────────────────────────
const listRides = async (req, res) => {
  try {
    const page = Math.max(1, parseInt(req.query.page) || 1);
    const limit = Math.min(50, Math.max(1, parseInt(req.query.limit) || 20));
    const skip = (page - 1) * limit;
    const status = req.query.status;
    const driverEmail = req.query.driverEmail ? String(req.query.driverEmail).trim().toLowerCase() : null;

    const query = {};
    if (status && ['available', 'accepted', 'full', 'started', 'completed', 'cancelled'].includes(status)) {
      query.status = status;
    }
    if (driverEmail) {
      if (driverEmail.length > MAX_FIELD_LENGTH) {
        return res.status(400).json({ error: 'Driver email filter too long.' });
      }
      query.riderEmail = driverEmail;
    }

    const [rides, total] = await Promise.all([
      Ride.find(query, { routePath: 0, chatMessages: 0 })
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean(),
      Ride.countDocuments(query),
    ]);

    // Decode map keys for riderDetails
    const { keyToEmail } = require('../utils/emailKey');
    rides.forEach(ride => {
      if (ride.riderDetails) {
        const decoded = {};
        for (const [key, value] of Object.entries(ride.riderDetails)) {
          decoded[keyToEmail(key)] = value;
        }
        ride.riderDetails = decoded;
      }
      if (ride.seatAllocations) {
        const decoded = {};
        for (const [key, value] of Object.entries(ride.seatAllocations)) {
          decoded[keyToEmail(key)] = value;
        }
        ride.seatAllocations = decoded;
      }
    });

    res.json({
      rides,
      pagination: { page, limit, total, pages: Math.ceil(total / limit) },
    });
  } catch (err) {
    logger.error('Admin listRides error:', err.message);
    res.status(500).json({ error: 'Server error fetching rides.' });
  }
};

// ── Get Ride Details (full, including chat) ─────────────────────────────────
const getRideById = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) {
      return res.status(400).json({ error: 'Invalid ride ID format.' });
    }
    const ride = await Ride.findById(req.params.id);
    if (!ride) return res.status(404).json({ error: 'Ride not found.' });
    res.json(ride);
  } catch (err) {
    logger.error('Admin getRideById error:', err.message);
    res.status(500).json({ error: 'Server error fetching ride.' });
  }
};

// ── Delete Specific Ride ────────────────────────────────────────────────────
const deleteRide = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) {
      return res.status(400).json({ error: 'Invalid ride ID format.' });
    }
    const ride = await Ride.findByIdAndDelete(req.params.id);
    if (!ride) return res.status(404).json({ error: 'Ride not found.' });

    // Notify connected users
    if (req.io) {
      req.emitRideEvent(req.params.id, 'ride_cancelled', { rideId: req.params.id, adminDeleted: true });
      req.emitRidePublic(req.params.id, 'ride_cancelled', { rideId: req.params.id, adminDeleted: true });
    }

    res.json({ message: 'Ride deleted successfully.' });
  } catch (err) {
    logger.error('Admin deleteRide error:', err.message);
    res.status(500).json({ error: 'Server error deleting ride.' });
  }
};

// ── Wipe All Rides ──────────────────────────────────────────────────────────
const wipeAllRides = async (req, res) => {
  try {
    const adminEmail = req.user?.email;
    if (!adminEmail) return res.status(401).json({ error: 'Unauthorized.' });

    await Ride.deleteMany({});
    logger.info(`[WipeAllRides] Admin ${adminEmail} wiped all rides.`);

    if (req.io) {
      req.io.emit('all_rides_wiped', { success: true });
    }

    res.json({ message: 'All rides have been permanently deleted.' });
  } catch (err) {
    logger.error('Admin wipeAllRides error:', err.message);
    res.status(500).json({ error: 'Server error wiping rides.' });
  }
};

// ── Force Cancel Ride ───────────────────────────────────────────────────────
const forceCancelRide = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) {
      return res.status(400).json({ error: 'Invalid ride ID format.' });
    }
    const ride = await Ride.findById(req.params.id);
    if (!ride) return res.status(404).json({ error: 'Ride not found.' });

    if (['completed', 'cancelled'].includes(ride.status)) {
      return res.status(400).json({ error: `Ride is already ${ride.status}.` });
    }

    // Auto-decline all pending requests
    if (ride.requests && ride.requests.length > 0) {
      for (const requester of ride.requests) {
        if (!ride.declined.includes(requester)) {
          ride.declined.push(requester);
        }
        if (req.emitToUser) {
          req.emitToUser(requester, 'ride_cancelled', { rideId: req.params.id, ride: ride.toJSON() });
        }
      }
      ride.requests = [];
    }

    ride.status = 'cancelled';
    await ride.save();

    if (req.io) {
      req.emitRideEvent(req.params.id, 'ride_cancelled', { rideId: req.params.id, ride: ride.toJSON(), adminCancelled: true });
      req.emitRidePublic(req.params.id, 'ride_cancelled', { rideId: req.params.id, ride: ride.toJSON(), adminCancelled: true });
    }

    res.json({ message: 'Ride force-cancelled by admin.', ride });
  } catch (err) {
    logger.error('Admin forceCancelRide error:', err.message);
    res.status(500).json({ error: 'Server error cancelling ride.' });
  }
};

// ── Platform Statistics ─────────────────────────────────────────────────────
const getStats = async (req, res) => {
  try {
    const [
      totalUsers,
      totalRides,
      availableRides,
      acceptedRides,
      startedRides,
      completedRides,
      cancelledRides,
      fullRides,
      recentUsers,
    ] = await Promise.all([
      User.countDocuments(),
      Ride.countDocuments(),
      Ride.countDocuments({ status: 'available' }),
      Ride.countDocuments({ status: 'accepted' }),
      Ride.countDocuments({ status: 'started' }),
      Ride.countDocuments({ status: 'completed' }),
      Ride.countDocuments({ status: 'cancelled' }),
      Ride.countDocuments({ status: 'full' }),
      User.find({}, { password: 0, refreshTokens: 0 })
        .sort({ createdAt: -1 })
        .limit(5)
        .lean(),
    ]);

    res.json({
      users: { total: totalUsers, recent: recentUsers },
      rides: {
        total: totalRides,
        available: availableRides,
        accepted: acceptedRides,
        started: startedRides,
        completed: completedRides,
        cancelled: cancelledRides,
        full: fullRides,
        active: availableRides + acceptedRides + startedRides + fullRides,
      },
    });
  } catch (err) {
    logger.error('Admin getStats error:', err.message);
    res.status(500).json({ error: 'Server error fetching stats.' });
  }
};

// ── User Trust & Moderation ───────────────────────────────────────────────────
const banUser = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) return res.status(400).json({ error: 'Invalid ID' });
    const user = await User.findByIdAndUpdate(req.params.id, { isBanned: true }, { new: true, projection: { password: 0 }});
    if (!user) return res.status(404).json({ error: 'User not found' });
    res.json({ message: `User ${user.email} has been banned.`, user });
  } catch (err) { res.status(500).json({ error: 'Server error banning user' }); }
};

const unbanUser = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) return res.status(400).json({ error: 'Invalid ID' });
    const user = await User.findByIdAndUpdate(req.params.id, { isBanned: false }, { new: true, projection: { password: 0 }});
    if (!user) return res.status(404).json({ error: 'User not found' });
    res.json({ message: `User ${user.email} has been unbanned.`, user });
  } catch (err) { res.status(500).json({ error: 'Server error unbanning user' }); }
};

async function cascadeVerificationStatus(email, newStatus) {
  const Ride = require('../models/ride');
  const { emailToKey } = require('../utils/emailKey');
  const emailKey = emailToKey(email);
  const rides = await Ride.find({
    $or: [
      { riderEmail: email },
      { passengers: email },
      { requests: email },
      { droppedPassengers: email },
      { declined: email },
      { kicked: email },
      { arrivedAt: email },
      { boardedPassengers: email }
    ]
  });

  for (const ride of rides) {
    let changed = false;
    if (ride.riderEmail === email && ride.driverVerificationStatus !== newStatus) {
      ride.driverVerificationStatus = newStatus;
      changed = true;
    }

    let details = ride.riderDetails.get(emailKey);
    if (details) {
      details.verificationStatus = newStatus;
      ride.riderDetails.set(emailKey, details);
      changed = true;
    }
    
    let legacyKey = email.replaceAll('.', '_dot_');
    let detailsLegacy = ride.riderDetails.get(legacyKey);
    if (detailsLegacy) {
      detailsLegacy.verificationStatus = newStatus;
      ride.riderDetails.set(legacyKey, detailsLegacy);
      changed = true;
    }
    
    if (changed) {
      ride.markModified('riderDetails');
      await ride.save();
    }
  }
}

const verifyDocuments = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) return res.status(400).json({ error: 'Invalid ID' });
    const user = await User.findByIdAndUpdate(req.params.id, { documentsVerified: true, verificationStatus: 'verified' }, { new: true, projection: { password: 0 }});
    if (!user) return res.status(404).json({ error: 'User not found' });
    await cascadeVerificationStatus(user.email, 'verified');
    res.json({ message: `Documents for ${user.email} verified.`, user });
  } catch (err) { res.status(500).json({ error: 'Server error verifying docs' }); }
};

const rejectVerification = async (req, res) => {
  try {
    if (!isValidObjectId(req.params.id)) return res.status(400).json({ error: 'Invalid ID' });
    const user = await User.findByIdAndUpdate(req.params.id, { verificationStatus: 'none', idUrl: '' }, { new: true, projection: { password: 0 }});
    if (!user) return res.status(404).json({ error: 'User not found' });
    await cascadeVerificationStatus(user.email, 'none');
    res.json({ message: `Verification rejected for ${user.email}.`, user });
  } catch (err) { res.status(500).json({ error: 'Server error rejecting verification' }); }
};

const listPendingVerifications = async (req, res) => {
  try {
    const users = await User.find({ verificationStatus: 'pending' }, { password: 0, refreshTokens: 0 }).sort({ updatedAt: -1 }).lean();
    res.json({ users });
  } catch (err) {
    logger.error('Admin listPendingVerifications error:', err.message);
    res.status(500).json({ error: 'Server error fetching pending verifications.' });
  }
};

// ── Sign-up Domain Allow-list ───────────────────────────────────────────────
// Only gates NEW sign-ups (signup OTP + register). Existing accounts, logins
// and admin-created users are never affected.
const AppSettings = require('../models/appSettings');
const { MAX_DOMAINS, normalizeDomain } = require('../utils/signupDomains');

function serializeDomainSettings(s) {
  if (!s) {
    const domain = normalizeDomain(process.env.ALLOWED_EMAIL_DOMAIN);
    return { enabled: !!domain, domains: domain ? [domain] : [] };
  }
  return {
    enabled: !!(s && s.signupDomainRestrictionEnabled),
    domains: (s && s.allowedSignupDomains) || [],
  };
}

const getSignupDomains = async (req, res) => {
  try {
    const s = await AppSettings.findOne({ key: 'global' }).lean();
    res.json(serializeDomainSettings(s));
  } catch (err) {
    logger.error('Admin getSignupDomains error:', err.message);
    res.status(500).json({ error: 'Server error fetching sign-up domains.' });
  }
};

const updateSignupDomains = async (req, res) => {
  try {
    const { enabled, domains } = req.body || {};
    const update = {};

    if (enabled !== undefined) {
      if (typeof enabled !== 'boolean') {
        return res.status(400).json({ error: '"enabled" must be true or false.' });
      }
      update.signupDomainRestrictionEnabled = enabled;
    }

    if (domains !== undefined) {
      if (!Array.isArray(domains) || domains.length > MAX_DOMAINS) {
        return res.status(400).json({ error: `"domains" must be a list of at most ${MAX_DOMAINS} domains.` });
      }
      const clean = [];
      for (const raw of domains) {
        const d = normalizeDomain(raw);
        if (!d) return res.status(400).json({ error: `"${String(raw).slice(0, 100)}" is not a valid domain.` });
        if (!clean.includes(d)) clean.push(d);
      }
      update.allowedSignupDomains = clean;
    }

    if (Object.keys(update).length === 0) {
      return res.status(400).json({ error: 'Nothing to update.' });
    }

    const initial = serializeDomainSettings(null);
    const defaults = {};
    if (enabled === undefined) defaults.signupDomainRestrictionEnabled = initial.enabled;
    if (domains === undefined) defaults.allowedSignupDomains = initial.domains;
    const s = await AppSettings.findOneAndUpdate(
      { key: 'global' },
      { $set: update, $setOnInsert: defaults },
      { returnDocument: 'after', upsert: true, lean: true }
    );
    logger.info(`Admin ${req.user && req.user.email} updated sign-up domains: enabled=${s.signupDomainRestrictionEnabled} domains=${(s.allowedSignupDomains || []).join(',')}`);
    res.json(serializeDomainSettings(s));
  } catch (err) {
    logger.error('Admin updateSignupDomains error:', err.message);
    res.status(500).json({ error: 'Server error updating sign-up domains.' });
  }
};

module.exports = {
  listUsers,
  getUserById,
  createUser,
  updateUser,
  deleteUserById,
  bulkDeleteUsers,
  listRides,
  getRideById,
  deleteRide,
  forceCancelRide,
  getStats,
  banUser,
  unbanUser,
  verifyDocuments,
  rejectVerification,
  listPendingVerifications,
  wipeAllRides,
  getSignupDomains,
  updateSignupDomains
};
