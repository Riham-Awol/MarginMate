import { prisma } from '../db/prisma.js';
import { effectivePermissions } from '../config/permissions.js';
import { forbidden, notFound } from '../utils/errors.js';
import { isUuid } from '../utils/ids.js';
import { getEntitlements } from '../services/entitlementService.js';
import { lowestPlanWith } from '../config/plans.js';
import { featureNotInPlan } from '../utils/errors.js';

/**
 * Resolves `:businessId` and verifies the caller is an ACTIVE member.
 * Non-members get 404 (not 403) so IDs of other businesses are not confirmed to exist.
 * Sets `req.ctx = { businessId, business, member, role, permissions, entitlements() }`.
 */
export async function businessScope(req, _res, next) {
  const { businessId } = req.params;
  if (!isUuid(businessId)) throw notFound('Business');
  const member = await prisma.businessMember.findFirst({
    where: { businessId, userId: req.auth.userId, status: 'ACTIVE', business: { deletedAt: null } },
    include: { business: true },
  });
  if (!member) throw notFound('Business');
  let entitlementsPromise;
  req.ctx = {
    businessId,
    business: member.business,
    member,
    role: member.role,
    permissions: effectivePermissions(member.role, member.permissions),
    entitlements: () => (entitlementsPromise ??= getEntitlements(businessId)),
  };
  next();
}

/** Requires every listed permission. */
export const requirePermission =
  (...perms) =>
  (req, _res, next) => {
    if (!perms.every((p) => req.ctx.permissions.has(p))) throw forbidden();
    next();
  };

/** Requires a plan feature flag (server-side entitlement check). */
export const requireFeature = (feature) => async (req, _res, next) => {
  const ent = await req.ctx.entitlements();
  if (!ent.features[feature]) throw featureNotInPlan(feature, lowestPlanWith(feature));
  next();
};
