import { prisma } from '../db/prisma.js';
import { FALLBACK_PLAN_CODE } from '../config/plans.js';

const ENTITLED_STATUSES = ['TRIALING', 'ACTIVE', 'GRACE'];

/**
 * Effective entitlements for a business, computed server-side (never trusted from the client).
 * Rules: docs/SUBSCRIPTIONS.md §3.
 */
export async function getEntitlements(businessId, db = prisma) {
  const now = new Date();
  const sub = await db.subscription.findFirst({
    where: { businessId, status: { in: ENTITLED_STATUSES } },
    include: { plan: true },
    orderBy: { createdAt: 'desc' },
  });
  const stillValid =
    sub &&
    (sub.status !== 'GRACE' || !sub.graceEndsAt || sub.graceEndsAt > now) &&
    (sub.status !== 'TRIALING' || !sub.trialEndsAt || sub.trialEndsAt > now) &&
    (sub.status !== 'ACTIVE' || !sub.currentPeriodEnd || sub.currentPeriodEnd > now || sub.plan.code === FALLBACK_PLAN_CODE);
  const plan = stillValid ? sub.plan : await db.subscriptionPlan.findUniqueOrThrow({ where: { code: FALLBACK_PLAN_CODE } });
  return {
    planCode: plan.code,
    planName: plan.name,
    subscriptionStatus: stillValid ? sub.status : null,
    ...plan.entitlements,
  };
}

/** Current usage counters shown next to plan limits. */
export async function getUsage(businessId, db = prisma) {
  const [activeProducts, staff, locations] = await Promise.all([
    db.product.count({ where: { businessId, isArchived: false, deletedAt: null } }),
    db.businessMember.count({ where: { businessId, role: { not: 'OWNER' }, status: { in: ['ACTIVE', 'INVITED'] } } }),
    db.inventoryLocation.count({ where: { businessId, isActive: true } }),
  ]);
  return { activeProducts, staff, locations };
}
