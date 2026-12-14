const mongoose = require('mongoose');

// Single-document collection for platform settings an admin can change at
// runtime (no redeploy needed). Always read/written via key: 'global'.
const AppSettingsSchema = new mongoose.Schema({
  key: { type: String, unique: true, required: true, default: 'global' },
  // Sign-up domain restriction. Only affects NEW sign-ups; existing accounts
  // keep working whatever this is set to.
  signupDomainRestrictionEnabled: { type: Boolean, default: false },
  allowedSignupDomains: { type: [String], default: [] },
}, { timestamps: true });

module.exports = mongoose.model('AppSettings', AppSettingsSchema);
