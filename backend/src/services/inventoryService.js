// Stock adjustments, purchases (stock-in), history, levels and valuation.
// Cost rules: docs/FINANCIAL_RULES.md §3.2 and §4.
import { prisma, Prisma } from '../db/prisma.js';
import { newId } from '../utils/ids.js';
import { notFound, ruleViolation, AppError } from '../utils/errors.js';
import { dec, round2, round4, moneyString, unitCostString, sum } from '../utils/money.js';
import { encodeCursor, decodeCursor, keysetWhere, pageResult } from '../utils/pagination.js';
import { audit } from './auditService.js';
import { recordChange } from './changeLogService.js';
import { assertCatalogRefs } from './catalogService.js';
import { applyMovement, lockLevel, onHandTotal, resolveLocationId, stockStatus } from './stockService.js';

const iso = (d) => (d ? d.toISOString() : null);
const canSeeCosts = (ctx) => ctx.permissions.has('costs.read');

export function serializeMovement(m, showCosts, names = new Map()) {
  return {
    id: m.id,
    variantId: m.variantId,
    locationId: m.locationId,
    type: m.type,
    bucket: m.bucket,
    quantity: m.quantity,
    quantityBefore: m.quantityBefore,
    quantityAfter: m.quantityAfter,
    ...(showCosts && { unitCost: unitCostString(m.unitCost) }),
    referenceType: m.referenceType,
    referenceId: m.referenceId,
    reason: m.reason,
    notes: m.notes,
    createdById: m.createdById,
    createdByName: names.get(m.createdById) ?? null,
    occurredAt: iso(m.occurredAt),
  };
}

async function loadVariant(db, businessId, variantId) {
  const v = await db.productVariant.findFirst({
    where: { id: variantId, businessId, deletedAt: null, product: { deletedAt: null } },
    include: { product: { select: { name: true } }, stockLevels: true },
  });
  if (!v) throw notFound('Variant');
  return v;
}

function inventoryRow(v, showCosts) {
  const onHand = v.stockLevels.reduce((a, l) => a + l.onHand, 0);
  const reserved = v.stockLevels.reduce((a, l) => a + l.reserved, 0);
  const quarantine = v.stockLevels.reduce((a, l) => a + l.quarantine, 0);
  const available = onHand - reserved;
  return {
    variantId: v.id,
    productId: v.productId,
    productName: v.product.name,
    variantName: v.name,
    isDefaultVariant: v.isDefault,
    sku: v.sku,
    onHand,
    reserved,
    available,
    quarantine,
    lowStockThreshold: v.lowStockThreshold,
    status: stockStatus(available, v.lowStockThreshold),
    ...(showCosts && { avgUnitCost: unitCostString(v.avgUnitCost), stockValue: moneyString(dec(Math.max(onHand, 0)).times(v.avgUnitCost)) }),
  };
}

// ── Adjustments ──
const OUT_ONLY = new Set(['DAMAGED', 'LOST']);
const IN_ONLY = new Set(['FOUND']);

/**
 * Corrects stock by a delta or to a counted quantity.
 * Losses (DAMAGED/LOST) are recorded at the current average cost so reports can value them.
 */
export async function adjustStock(tx, ctx, userId, input, meta) {
  const variant = await loadVariant(tx, ctx.businessId, input.variantId);
  const locationId = await resolveLocationId(tx, ctx.businessId, input.locationId);
  const level = await lockLevel(tx, ctx.businessId, variant.id, locationId);
  const delta = input.countedQuantity !== undefined ? input.countedQuantity - level.onHand : input.quantityDelta;

  if (delta !== 0) {
    if (delta > 0 && OUT_ONLY.has(input.reason)) throw ruleViolation(`${input.reason} can only remove stock.`, { field: 'reason' });
    if (delta < 0 && IN_ONLY.has(input.reason)) throw ruleViolation(`${input.reason} can only add stock.`, { field: 'reason' });
    if (level.onHand + delta < 0) {
      throw new AppError(422, 'INSUFFICIENT_STOCK', `Only ${level.onHand} in stock.`, { onHand: level.onHand, requested: -delta });
    }
  }

  let movement = null;
  if (delta !== 0) {
    const type = delta > 0 ? 'ADJUSTMENT_IN' : input.reason === 'DAMAGED' ? 'DAMAGED' : 'ADJUSTMENT_OUT';
    const adjustmentId = newId();
    movement = await applyMovement(tx, {
      businessId: ctx.businessId,
      variantId: variant.id,
      locationId,
      quantity: delta,
      type,
      unitCost: variant.avgUnitCost,
      referenceType: 'ADJUSTMENT',
      referenceId: adjustmentId,
      reason: input.reason,
      notes: input.notes ?? null,
      createdById: userId,
      occurredAt: input.occurredAt ? new Date(input.occurredAt) : new Date(),
    });
    await audit(
      {
        businessId: ctx.businessId,
        actorUserId: userId,
        action: 'stock.adjust',
        entityType: 'product_variant',
        entityId: variant.id,
        before: { onHand: level.onHand },
        after: { onHand: level.onHand + delta, reason: input.reason, notes: input.notes ?? null },
        meta,
      },
      tx,
    );
  }
  const fresh = await loadVariant(tx, ctx.businessId, variant.id);
  return { movement: movement && serializeMovement(movement, canSeeCosts(ctx)), stock: inventoryRow(fresh, canSeeCosts(ctx)) };
}

// ── Purchases ──
async function nextPoNumber(tx, businessId) {
  // Business row is locked by the caller, so numbering is gap-free and race-safe.
  const count = await tx.purchaseOrder.count({ where: { businessId } });
  return `PO-${String(count + 1).padStart(4, '0')}`;
}

/** Moving weighted average (FINANCIAL_RULES §4). Negative or zero stock restarts at the new cost. */
export function weightedAverage(oldQty, oldAvg, qty, unitCost) {
  if (oldQty <= 0) return round4(unitCost);
  return round4(dec(oldQty).times(oldAvg).plus(dec(qty).times(unitCost)).div(oldQty + qty));
}

function serializePurchase(po) {
  const items = po.items.map((i) => ({
    id: i.id,
    variantId: i.variantId,
    productName: i.variant.product.name,
    variantName: i.variant.name,
    quantity: i.quantity,
    unitCost: unitCostString(i.unitCost),
    lineTotal: moneyString(i.lineTotal),
  }));
  return {
    id: po.id,
    poNumber: po.poNumber,
    status: po.status,
    supplierId: po.supplierId,
    supplierName: po.supplier?.name ?? null,
    currency: po.currency,
    totalCost: moneyString(po.totalCost),
    amountPaid: moneyString(po.amountPaid),
    balanceDue: moneyString(dec(po.totalCost).minus(po.amountPaid)),
    receivedAt: iso(po.receivedAt),
    notes: po.notes,
    items,
    createdAt: iso(po.createdAt),
  };
}

const purchaseInclude = {
  supplier: { select: { name: true } },
  items: { orderBy: { createdAt: 'asc' }, include: { variant: { select: { name: true, product: { select: { name: true } } } } } },
};

/**
 * Records goods received from a supplier: stock in, new average cost, optional payment (cash-out,
 * never an operating expense — FINANCIAL_RULES §4). All or nothing.
 */
export async function createPurchase(tx, ctx, userId, input, meta) {
  await tx.$queryRaw`SELECT id FROM businesses WHERE id = ${ctx.businessId}::uuid FOR NO KEY UPDATE`;
  await assertCatalogRefs(tx, ctx.businessId, { supplierId: input.supplierId });
  const locationId = await resolveLocationId(tx, ctx.businessId, input.locationId);

  // Lock variants in a fixed order so concurrent purchases cannot deadlock.
  const variantIds = [...new Set(input.items.map((i) => i.variantId))].sort();
  const locked = await tx.$queryRaw`
    SELECT id FROM product_variants
    WHERE id IN (${Prisma.join(variantIds.map((id) => Prisma.sql`${id}::uuid`))})
      AND business_id = ${ctx.businessId}::uuid AND deleted_at IS NULL
    ORDER BY id FOR NO KEY UPDATE`;
  if (locked.length !== variantIds.length) throw notFound('Variant');

  const lines = input.items.map((i) => ({ ...i, id: newId(), lineTotal: round2(dec(i.quantity).times(i.unitCost)) }));
  const totalCost = round2(sum(lines.map((l) => l.lineTotal)));
  const paid = input.payment ? round2(input.payment.amount) : dec(0);
  if (paid.gt(totalCost)) throw ruleViolation('The amount paid is more than the purchase total.', { field: 'payment.amount', totalCost: moneyString(totalCost) });
  if (input.payment) {
    const pm = await tx.paymentMethod.findFirst({ where: { id: input.payment.paymentMethodId, businessId: ctx.businessId, isActive: true } });
    if (!pm) throw notFound('Payment method');
  }

  const receivedAt = input.receivedAt ? new Date(input.receivedAt) : new Date();
  const currency = ctx.business.baseCurrency;
  const po = await tx.purchaseOrder.create({
    data: {
      id: input.id ?? newId(),
      businessId: ctx.businessId,
      supplierId: input.supplierId ?? null,
      poNumber: await nextPoNumber(tx, ctx.businessId),
      status: 'RECEIVED',
      currency,
      totalCost,
      amountPaid: paid,
      paymentMethodId: input.payment?.paymentMethodId ?? null,
      orderedAt: receivedAt,
      receivedAt,
      notes: input.notes ?? null,
      createdById: userId,
    },
  });

  for (const line of lines) {
    await tx.purchaseOrderItem.create({
      data: {
        id: line.id,
        businessId: ctx.businessId,
        purchaseOrderId: po.id,
        variantId: line.variantId,
        quantity: line.quantity,
        receivedQuantity: line.quantity,
        unitCost: line.unitCost,
        lineTotal: line.lineTotal,
      },
    });
    const variant = await tx.productVariant.findUniqueOrThrow({ where: { id: line.variantId } });
    const oldQty = await onHandTotal(tx, line.variantId);
    const newAvg = weightedAverage(oldQty, variant.avgUnitCost, line.quantity, line.unitCost);
    await applyMovement(tx, {
      businessId: ctx.businessId,
      variantId: line.variantId,
      locationId,
      quantity: line.quantity,
      type: 'PURCHASE',
      unitCost: line.unitCost,
      referenceType: 'PURCHASE_ORDER_ITEM',
      referenceId: line.id,
      createdById: userId,
      occurredAt: receivedAt,
    });
    // The latest purchase price becomes the default cost shown when adding stock next time.
    await tx.productVariant.update({
      where: { id: line.variantId },
      data: { avgUnitCost: newAvg, defaultPurchaseCost: line.unitCost, version: { increment: 1 } },
    });
    await recordChange(tx, ctx.businessId, 'product_variant', line.variantId);
  }

  if (input.payment) {
    await tx.payment.create({
      data: {
        id: newId(),
        businessId: ctx.businessId,
        direction: 'OUT',
        purpose: 'SUPPLIER_PAYMENT',
        supplierId: input.supplierId ?? null,
        paymentMethodId: input.payment.paymentMethodId,
        amount: paid,
        currency,
        receivedAt,
        reference: input.payment.reference ?? null,
        purchaseOrderId: po.id,
        createdById: userId,
      },
    });
  }
  await recordChange(tx, ctx.businessId, 'purchase_order', po.id);
  await audit(
    { businessId: ctx.businessId, actorUserId: userId, action: 'purchase.create', entityType: 'purchase_order', entityId: po.id, after: { poNumber: po.poNumber, totalCost: moneyString(totalCost), amountPaid: moneyString(paid), items: lines.length }, meta },
    tx,
  );
  return serializePurchase(await tx.purchaseOrder.findUniqueOrThrow({ where: { id: po.id }, include: purchaseInclude }));
}

export async function listPurchases(ctx, { limit, cursor, supplierId }) {
  const rows = await prisma.purchaseOrder.findMany({
    where: { businessId: ctx.businessId, ...(supplierId && { supplierId }), ...keysetWhere(cursor) },
    orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
    take: limit + 1,
    include: purchaseInclude,
  });
  const page = pageResult(rows, limit);
  return { items: page.items.map(serializePurchase), nextCursor: page.nextCursor };
}

export async function getPurchase(ctx, id) {
  const po = await prisma.purchaseOrder.findFirst({ where: { id, businessId: ctx.businessId }, include: purchaseInclude });
  if (!po) throw notFound('Purchase');
  return serializePurchase(po);
}

// ── History, levels, valuation ──
export async function listMovements(ctx, variantId, { limit, cursor }) {
  await loadVariant(prisma, ctx.businessId, variantId);
  const c = decodeCursor(cursor);
  const where = {
    businessId: ctx.businessId,
    variantId,
    ...(c && { OR: [{ occurredAt: { lt: new Date(c.t) } }, { occurredAt: new Date(c.t), id: { lt: c.id } }] }),
  };
  const rows = await prisma.stockMovement.findMany({ where, orderBy: [{ occurredAt: 'desc' }, { id: 'desc' }], take: limit + 1 });
  const hasMore = rows.length > limit;
  const items = rows.slice(0, limit);
  const userIds = [...new Set(items.map((m) => m.createdById).filter(Boolean))];
  const users = await prisma.user.findMany({ where: { id: { in: userIds } }, select: { id: true, fullName: true } });
  const names = new Map(users.map((u) => [u.id, u.fullName]));
  const last = items.at(-1);
  return {
    items: items.map((m) => serializeMovement(m, canSeeCosts(ctx), names)),
    nextCursor: hasMore && last ? encodeCursor({ t: last.occurredAt.toISOString(), id: last.id }) : null,
  };
}

/** Stock per variant (live variants of live products, archived included only if they still hold stock). */
export async function listInventory(ctx, { limit, cursor, stockStatus: statuses, q }, { lowOnly = false } = {}) {
  const offset = cursor ? Number(decodeCursor(cursor)?.o ?? 0) : 0;
  const variants = await prisma.productVariant.findMany({
    where: {
      businessId: ctx.businessId,
      deletedAt: null,
      isArchived: false,
      product: { deletedAt: null, isArchived: false, ...(q && { name: { contains: q, mode: 'insensitive' } }) },
    },
    include: { product: { select: { name: true } }, stockLevels: true },
    orderBy: [{ product: { name: 'asc' } }, { isDefault: 'desc' }, { name: 'asc' }],
  });
  const wanted = lowOnly ? ['LOW', 'OUT'] : statuses;
  const rows = variants.map((v) => inventoryRow(v, canSeeCosts(ctx))).filter((r) => !wanted?.length || wanted.includes(r.status));
  if (lowOnly) rows.sort((a, b) => a.available - b.available || a.productName.localeCompare(b.productName));
  const items = rows.slice(offset, offset + limit);
  return { items, nextCursor: rows.length > offset + limit ? encodeCursor({ o: offset + limit }) : null };
}

/**
 * Inventory value = Σ on_hand × avg_unit_cost (FINANCIAL_RULES §2). Quarantined goods are shown
 * separately; negative stock (sold before recorded) adds no value and is counted for attention.
 */
export async function valuation(ctx) {
  const variants = await prisma.productVariant.findMany({
    where: { businessId: ctx.businessId, deletedAt: null, product: { deletedAt: null } },
    select: { avgUnitCost: true, stockLevels: { select: { onHand: true, quarantine: true } } },
  });
  let totalUnits = 0;
  let quarantineUnits = 0;
  let value = dec(0);
  let qValue = dec(0);
  let withStock = 0;
  let negative = 0;
  let missingCost = 0;
  for (const v of variants) {
    const onHand = v.stockLevels.reduce((a, l) => a + l.onHand, 0);
    const quarantine = v.stockLevels.reduce((a, l) => a + l.quarantine, 0);
    if (onHand < 0) negative++;
    if (onHand > 0) {
      withStock++;
      totalUnits += onHand;
      value = value.plus(dec(onHand).times(v.avgUnitCost));
      if (dec(v.avgUnitCost).isZero()) missingCost++;
    }
    quarantineUnits += quarantine;
    qValue = qValue.plus(dec(quarantine).times(v.avgUnitCost));
  }
  return {
    currency: ctx.business.baseCurrency,
    totalUnits,
    stockValue: moneyString(value),
    quarantineUnits,
    quarantineValue: moneyString(qValue),
    variantsWithStock: withStock,
    variantsWithNegativeStock: negative,
    variantsMissingCost: missingCost,
  };
}

/**
 * Units added to and removed from sellable stock per calendar day in the business timezone, for the
 * last `days` days including today. Left out: opening stock (goods the business already had, see
 * FINANCIAL_RULES §4) and transfers between its own locations (the same goods both added and removed).
 */
export async function movementSummary(ctx, { days }) {
  const tz = ctx.business.timezone;
  const rows = await prisma.$queryRaw`
    WITH span AS (
      SELECT generate_series(today - (${days}::int - 1), today, interval '1 day')::date AS day
      FROM (SELECT (now() AT TIME ZONE ${tz})::date AS today) t
    ), moved AS (
      SELECT (occurred_at AT TIME ZONE ${tz})::date AS day,
             SUM(GREATEST(quantity, 0))::int AS added,
             SUM(GREATEST(-quantity, 0))::int AS removed
      FROM stock_movements
      WHERE business_id = ${ctx.businessId}::uuid AND bucket = 'ON_HAND'
        AND type NOT IN ('INITIAL', 'TRANSFER_IN', 'TRANSFER_OUT')
        AND occurred_at >= now() - make_interval(days => ${days}::int + 1)
      GROUP BY 1
    )
    SELECT to_char(span.day, 'YYYY-MM-DD') AS date, COALESCE(moved.added, 0) AS added, COALESCE(moved.removed, 0) AS removed
    FROM span LEFT JOIN moved USING (day) ORDER BY span.day`;
  return { timezone: tz, days: rows };
}
