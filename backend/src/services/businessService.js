import { prisma, withTransaction } from '../db/prisma.js';
import { env } from '../config/env.js';
import { newId } from '../utils/ids.js';
import { badRequest, conflict, notFound, planLimit, versionConflict } from '../utils/errors.js';
import { countryDefaults, isSupportedCurrency } from '../utils/currency.js';
import { defaultPaymentMethods, FALLBACK_PLAN_CODE } from '../config/plans.js';
import { serializeBusiness } from '../utils/serializers.js';
import { audit } from './auditService.js';
import { recordChange } from './changeLogService.js';

export const DEFAULT_SETTINGS = Object.freeze({
  allowBackorder: false,
  weekStartsOn: 1, // Monday
  receiptFooter: null,
  currencySymbolStyle: 'code', // "ETB 1,250.00" | "symbol" → "Br 1,250.00"
});

/**
 * Creates a business with everything it needs on day one: owner membership, default location,
 * payment methods and a Free subscription — in one transaction.
 * Idempotent when the client supplies `id` (retrying returns the same business).
 */
export async function createBusiness(user, input, meta) {
  if (input.id) {
    const existing = await prisma.business.findUnique({ where: { id: input.id } });
    if (existing) {
      if (existing.ownerUserId !== user.id || existing.deletedAt) throw conflict('DUPLICATE', 'This business ID is already in use.');
      return { business: serializeBusiness(existing), created: false };
    }
  }

  const defaults = countryDefaults(input.countryCode);
  const baseCurrency = input.baseCurrency ?? defaults.currency;
  if (!baseCurrency) throw badRequest('CURRENCY_REQUIRED', 'Choose the currency your business uses.');
  if (!isSupportedCurrency(baseCurrency)) throw badRequest('UNSUPPORTED_CURRENCY', `${baseCurrency} is not supported yet.`);

  const freePlan = await prisma.subscriptionPlan.findUnique({ where: { code: FALLBACK_PLAN_CODE } });
  if (!freePlan) throw new Error('Subscription plans are not seeded. Run `npm run db:seed`.');

  const business = await withTransaction(async (tx) => {
    // Serialize concurrent creations by the same user so the ownership limit cannot be raced.
    await tx.$queryRaw`SELECT id FROM users WHERE id = ${user.id}::uuid FOR NO KEY UPDATE`;
    const owned = await tx.business.count({ where: { ownerUserId: user.id, deletedAt: null } });
    if (owned >= env.MAX_OWNED_BUSINESSES) {
      throw planLimit(`${env.MAX_OWNED_BUSINESSES} business${env.MAX_OWNED_BUSINESSES === 1 ? '' : 'es'} per account`, {
        limit: env.MAX_OWNED_BUSINESSES,
      });
    }

    const b = await tx.business.create({
      data: {
        id: input.id ?? newId(),
        ownerUserId: user.id,
        name: input.name,
        businessType: input.businessType,
        countryCode: input.countryCode,
        baseCurrency,
        timezone: input.timezone ?? defaults.timezone,
        defaultLocale: input.defaultLocale ?? user.preferredLocale ?? defaults.locale,
        phone: input.phone ?? null,
        email: input.email ?? null,
        address: input.address ?? null,
        settings: { ...DEFAULT_SETTINGS, ...(input.settings ?? {}) },
      },
    });
    await tx.businessMember.create({
      data: { id: newId(), businessId: b.id, userId: user.id, role: 'OWNER', status: 'ACTIVE', joinedAt: new Date() },
    });
    await tx.inventoryLocation.create({ data: { id: newId(), businessId: b.id, name: 'Main', isDefault: true } });
    const methods = defaultPaymentMethods(input.countryCode).map((m) => ({ id: newId(), businessId: b.id, ...m }));
    await tx.paymentMethod.createMany({ data: methods });
    const subscription = await tx.subscription.create({
      data: { id: newId(), businessId: b.id, planId: freePlan.id, status: 'ACTIVE', currentPeriodStart: new Date() },
    });
    await tx.subscriptionEvent.create({
      data: { id: newId(), businessId: b.id, subscriptionId: subscription.id, type: 'CREATED', payload: { planCode: 'FREE' } },
    });

    await recordChange(tx, b.id, 'business', b.id);
    for (const m of methods) await recordChange(tx, b.id, 'payment_method', m.id);
    await audit({ businessId: b.id, actorUserId: user.id, action: 'business.create', entityType: 'business', entityId: b.id, after: serializeBusiness(b), meta }, tx);
    return b;
  });
  return { business: serializeBusiness(business), created: true };
}

export async function updateBusiness(ctx, actorUserId, { version, settings, ...changes }, meta) {
  if (changes.baseCurrency && !isSupportedCurrency(changes.baseCurrency)) {
    throw badRequest('UNSUPPORTED_CURRENCY', `${changes.baseCurrency} is not supported yet.`);
  }
  const updated = await withTransaction(async (tx) => {
    const current = await tx.business.findUnique({ where: { id: ctx.businessId } });
    if (!current || current.deletedAt) throw notFound('Business');
    const data = { ...changes, version: { increment: 1 } };
    if (settings) data.settings = { ...DEFAULT_SETTINGS, ...current.settings, ...settings };
    // Optimistic concurrency: the update only applies to the version the client saw.
    const { count } = await tx.business.updateMany({ where: { id: ctx.businessId, version }, data });
    if (count !== 1) throw versionConflict(current.version);
    const after = await tx.business.findUniqueOrThrow({ where: { id: ctx.businessId } });
    await recordChange(tx, ctx.businessId, 'business', ctx.businessId);
    const before = serializeBusiness(current);
    await audit(
      {
        businessId: ctx.businessId,
        actorUserId,
        // Currency changes are called out: they affect only new transactions (FINANCIAL_RULES §1).
        action: changes.baseCurrency && changes.baseCurrency !== current.baseCurrency ? 'business.currency_change' : 'business.update',
        entityType: 'business',
        entityId: ctx.businessId,
        before,
        after: serializeBusiness(after),
        meta,
      },
      tx,
    );
    return after;
  });
  return serializeBusiness(updated);
}

export async function listMyBusinesses(userId) {
  const memberships = await prisma.businessMember.findMany({
    where: { userId, status: 'ACTIVE', business: { deletedAt: null } },
    include: { business: true },
    orderBy: { createdAt: 'asc' },
  });
  return memberships.map((m) => ({ ...serializeBusiness(m.business), role: m.role }));
}
