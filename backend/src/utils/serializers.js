// Response shapes. Only whitelisted fields leave the server — never password hashes or token hashes.
import { moneyString } from './money.js';

const iso = (d) => (d ? d.toISOString() : null);

export const serializeUser = (u) => ({
  id: u.id,
  email: u.email,
  fullName: u.fullName,
  phone: u.phone,
  preferredLocale: u.preferredLocale,
  emailVerified: Boolean(u.emailVerifiedAt),
  status: u.status,
  deletionRequestedAt: iso(u.deletionRequestedAt),
  createdAt: iso(u.createdAt),
});

export const serializeBusiness = (b) => ({
  id: b.id,
  name: b.name,
  businessType: b.businessType,
  countryCode: b.countryCode,
  baseCurrency: b.baseCurrency,
  timezone: b.timezone,
  defaultLocale: b.defaultLocale,
  logoFileId: b.logoFileId,
  phone: b.phone,
  email: b.email,
  address: b.address,
  settings: b.settings,
  ownerUserId: b.ownerUserId,
  version: b.version,
  createdAt: iso(b.createdAt),
  updatedAt: iso(b.updatedAt),
});

export const serializeMember = (m) => ({
  id: m.id,
  businessId: m.businessId,
  userId: m.userId,
  fullName: m.user?.fullName ?? null,
  email: m.user?.email ?? m.invitedEmail ?? null,
  role: m.role,
  permissions: m.permissions,
  status: m.status,
  inviteExpiresAt: iso(m.inviteExpiresAt),
  joinedAt: iso(m.joinedAt),
  removedAt: iso(m.removedAt),
  version: m.version,
  createdAt: iso(m.createdAt),
});

export const serializePaymentMethod = (p) => ({
  id: p.id,
  name: p.name,
  type: p.type,
  isActive: p.isActive,
  sortOrder: p.sortOrder,
  version: p.version,
  updatedAt: iso(p.updatedAt),
});

export const serializePlan = (plan, prices) => ({
  code: plan.code,
  name: plan.name,
  description: plan.description,
  trialDays: plan.trialDays,
  entitlements: plan.entitlements,
  prices: prices.map((p) => ({
    id: p.id,
    currency: p.currency,
    amount: moneyString(p.amount),
    interval: p.interval,
    region: p.region,
  })),
});

export const serializeAuditLog = (a) => ({
  id: a.id,
  actorUserId: a.actorUserId,
  action: a.action,
  entityType: a.entityType,
  entityId: a.entityId,
  before: a.before,
  after: a.after,
  createdAt: iso(a.createdAt),
});
