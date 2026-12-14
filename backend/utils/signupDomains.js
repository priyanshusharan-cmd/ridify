const MAX_DOMAINS = 100;
const DOMAIN_RE = /^(?=.{1,253}$)([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$/;

/**
 * Turns admin input into a bare domain. Accepts "bmsc.ac.in", "@bmsc.ac.in"
 * or a full address like "someone@bmsc.ac.in". Returns null when invalid.
 */
function normalizeDomain(input) {
  if (typeof input !== 'string') return null;
  let d = input.trim().toLowerCase();
  if (d.includes('@')) d = d.slice(d.lastIndexOf('@') + 1);
  d = d.replace(/\.+$/, '');
  return DOMAIN_RE.test(d) ? d : null;
}

function emailDomain(email) {
  const at = String(email || '').lastIndexOf('@');
  return at === -1 ? '' : String(email).slice(at + 1).trim().toLowerCase();
}

/**
 * Pure policy check. `policy` is { enabled, domains }.
 * Restriction is active only when enabled AND the list is non-empty;
 * an empty list means every domain is allowed. Matching is exact
 * (bmsc.ac.in does not admit cs.bmsc.ac.in).
 */
function isEmailAllowedBy(policy, email) {
  if (!policy || !policy.enabled || !policy.domains || policy.domains.length === 0) return true;
  return policy.domains.includes(emailDomain(email));
}

/**
 * Effective policy for sign-ups. The admin-panel setting wins when it is
 * saved, including when disabled. Until then the legacy
 * ALLOWED_EMAIL_DOMAIN env var (if set) applies, as before.
 */
async function getSignupDomainPolicy() {
  const AppSettings = require('../models/appSettings');
  const s = await AppSettings.findOne({ key: 'global' }).lean();
  if (s) return { enabled: !!s.signupDomainRestrictionEnabled, domains: s.allowedSignupDomains || [] };
  const envDomain = normalizeDomain(process.env.ALLOWED_EMAIL_DOMAIN || '');
  if (envDomain) return { enabled: true, domains: [envDomain] };
  return { enabled: false, domains: [] };
}

function domainRejectionMessage(policy) {
  const list = policy.domains.map(d => `@${d}`).join(', ');
  return `New sign-ups are limited to ${list} email addresses.`;
}

module.exports = { MAX_DOMAINS, normalizeDomain, emailDomain, isEmailAllowedBy, getSignupDomainPolicy, domainRejectionMessage };
