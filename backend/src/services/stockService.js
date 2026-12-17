// The only code that changes stock. Every change is a row in the append-only `stock_movements`
// ledger plus the matching update of `stock_levels`, in the same transaction, under a row lock.
// Invariant (tested): for every level, on_hand = Σ ON_HAND movements and quarantine = Σ QUARANTINE movements.
import { newId } from '../utils/ids.js';
import { notFound } from '../utils/errors.js';
import { recordChange } from './changeLogService.js';

/** The business's default (main) location. */
export async function defaultLocationId(tx, businessId) {
  const loc = await tx.inventoryLocation.findFirst({ where: { businessId, isDefault: true, isActive: true }, select: { id: true } });
  if (!loc) throw new Error(`Business ${businessId} has no default location`);
  return loc.id;
}

/** Validates a location belongs to the business (or returns the default). */
export async function resolveLocationId(tx, businessId, locationId) {
  if (!locationId) return defaultLocationId(tx, businessId);
  const loc = await tx.inventoryLocation.findFirst({ where: { id: locationId, businessId, isActive: true }, select: { id: true } });
  if (!loc) throw notFound('Location');
  return loc.id;
}

/** Creates the level row if missing, then locks it for the rest of the transaction. */
export async function lockLevel(tx, businessId, variantId, locationId) {
  await tx.$executeRaw`
    INSERT INTO stock_levels (id, business_id, variant_id, location_id, on_hand, reserved, quarantine, version, created_at, updated_at)
    VALUES (${newId()}::uuid, ${businessId}::uuid, ${variantId}::uuid, ${locationId}::uuid, 0, 0, 0, 1, now(), now())
    ON CONFLICT (variant_id, location_id) DO NOTHING`;
  const [row] = await tx.$queryRaw`
    SELECT id, on_hand AS "onHand", reserved, quarantine FROM stock_levels
    WHERE variant_id = ${variantId}::uuid AND location_id = ${locationId}::uuid FOR NO KEY UPDATE`;
  return row;
}

/**
 * Applies one ledger movement.
 * @param {import('@prisma/client').Prisma.TransactionClient} tx
 * @param {{ businessId: string, variantId: string, locationId: string, quantity: number,
 *   type: string, bucket?: 'ON_HAND'|'QUARANTINE', unitCost?: import('decimal.js').Decimal|string|null,
 *   referenceType: string, referenceId?: string|null, reason?: string|null, notes?: string|null,
 *   createdById?: string|null, occurredAt?: Date, opId?: string|null }} m
 */
export async function applyMovement(tx, m) {
  const bucket = m.bucket ?? 'ON_HAND';
  const level = await lockLevel(tx, m.businessId, m.variantId, m.locationId);
  const before = bucket === 'ON_HAND' ? level.onHand : level.quarantine;
  const after = before + m.quantity;
  await tx.stockLevel.update({
    where: { id: level.id },
    data: { ...(bucket === 'ON_HAND' ? { onHand: after } : { quarantine: after }), version: { increment: 1 } },
  });
  const movement = await tx.stockMovement.create({
    data: {
      id: newId(),
      businessId: m.businessId,
      variantId: m.variantId,
      locationId: m.locationId,
      type: m.type,
      bucket,
      quantity: m.quantity,
      quantityBefore: before,
      quantityAfter: after,
      unitCost: m.unitCost ?? null,
      referenceType: m.referenceType,
      referenceId: m.referenceId ?? null,
      reason: m.reason ?? null,
      notes: m.notes ?? null,
      createdById: m.createdById ?? null,
      occurredAt: m.occurredAt ?? new Date(),
      opId: m.opId ?? null,
    },
  });
  await recordChange(tx, m.businessId, 'stock_level', level.id);
  return movement;
}

/** Total units on hand for a variant across all locations (used by weighted-average cost). */
export async function onHandTotal(tx, variantId) {
  const agg = await tx.stockLevel.aggregate({ where: { variantId }, _sum: { onHand: true } });
  return agg._sum.onHand ?? 0;
}

/** IN / LOW / OUT from available units and the low-stock threshold. */
export function stockStatus(available, threshold) {
  if (available <= 0) return 'OUT';
  if (threshold > 0 && available <= threshold) return 'LOW';
  return 'IN';
}

/** Sums a variant's levels into the API's stock summary. */
export function summarizeLevels(levels, threshold) {
  const onHand = levels.reduce((a, l) => a + l.onHand, 0);
  const reserved = levels.reduce((a, l) => a + l.reserved, 0);
  const quarantine = levels.reduce((a, l) => a + l.quarantine, 0);
  const available = onHand - reserved;
  return { onHand, reserved, available, quarantine, status: stockStatus(available, threshold) };
}
