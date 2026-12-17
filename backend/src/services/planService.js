import { prisma } from '../db/prisma.js';
import { serializePlan } from '../utils/serializers.js';

/** Public plan catalogue for a pricing region (ET = Ethiopia, INTL = international). */
export async function listPlans(region) {
  const plans = await prisma.subscriptionPlan.findMany({
    where: { isActive: true },
    include: { prices: { where: { isActive: true, region } } },
    orderBy: { sortOrder: 'asc' },
  });
  return plans.map((p) => serializePlan(p, p.prices));
}
