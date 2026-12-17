// Products and variants. Stock changes go through stockService; costs are hidden without `costs.read`.
import { prisma, withTransaction, Prisma } from '../db/prisma.js';
import { newId } from '../utils/ids.js';
import { conflict, featureNotInPlan, forbidden, notFound, planLimit, ruleViolation, versionConflict } from '../utils/errors.js';
import { dec, moneyString, unitCostString } from '../utils/money.js';
import { encodeCursor, decodeCursor } from '../utils/pagination.js';
import { lowestPlanWith } from '../config/plans.js';
import { getEntitlements } from './entitlementService.js';
import { audit } from './auditService.js';
import { recordChange } from './changeLogService.js';
import { assertCatalogRefs } from './catalogService.js';
import { applyMovement, defaultLocationId, summarizeLevels } from './stockService.js';
import { assertImageFile } from './fileService.js';

const iso = (d) => (d ? d.toISOString() : null);
const canSeeCosts = (ctx) => ctx.permissions.has('costs.read');

const productInclude = {
  category: { select: { name: true, deletedAt: true } },
  supplier: { select: { name: true, deletedAt: true } },
  variants: { where: { deletedAt: null }, orderBy: [{ isDefault: 'desc' }, { createdAt: 'asc' }], include: { stockLevels: true } },
};

export function serializeVariant(v, showCosts) {
  return {
    id: v.id,
    productId: v.productId,
    name: v.name,
    attributes: v.attributes ?? {},
    sku: v.sku,
    barcode: v.barcode,
    sellingPrice: moneyString(v.sellingPrice),
    currency: v.currency,
    ...(showCosts && { purchaseCost: unitCostString(v.defaultPurchaseCost), avgUnitCost: unitCostString(v.avgUnitCost) }),
    lowStockThreshold: v.lowStockThreshold,
    isDefault: v.isDefault,
    isArchived: v.isArchived,
    stock: summarizeLevels(v.stockLevels ?? [], v.lowStockThreshold),
    version: v.version,
    updatedAt: iso(v.updatedAt),
  };
}

/** Product-level stock: OUT if every active variant is out, LOW if any is low or out. */
function productStock(variants) {
  const active = variants.filter((v) => !v.isArchived);
  const sum = (k) => active.reduce((a, v) => a + v.stock[k], 0);
  const statuses = active.map((v) => v.stock.status);
  const status = !active.length || statuses.every((s) => s === 'OUT') ? 'OUT' : statuses.some((s) => s !== 'IN') ? 'LOW' : 'IN';
  return { onHand: sum('onHand'), reserved: sum('reserved'), available: sum('available'), quarantine: sum('quarantine'), status };
}

export function serializeProduct(p, showCosts) {
  const variants = p.variants.map((v) => serializeVariant(v, showCosts));
  const prices = p.variants.filter((v) => !v.isArchived).map((v) => dec(v.sellingPrice));
  const min = prices.length ? prices.reduce((a, b) => (b.lt(a) ? b : a)) : null;
  const max = prices.length ? prices.reduce((a, b) => (b.gt(a) ? b : a)) : null;
  return {
    id: p.id,
    name: p.name,
    description: p.description,
    categoryId: p.categoryId,
    categoryName: p.category && !p.category.deletedAt ? p.category.name : null,
    supplierId: p.supplierId,
    supplierName: p.supplier && !p.supplier.deletedAt ? p.supplier.name : null,
    imageFileId: p.imageFileId,
    hasVariants: p.hasVariants,
    isArchived: p.isArchived,
    variants,
    stock: productStock(variants),
    priceRange: min ? { min: moneyString(min), max: moneyString(max) } : null,
    version: p.version,
    createdAt: iso(p.createdAt),
    updatedAt: iso(p.updatedAt),
  };
}

async function loadProduct(db, businessId, id) {
  const p = await db.product.findFirst({ where: { id, businessId, deletedAt: null }, include: productInclude });
  if (!p) throw notFound('Product');
  return p;
}

export async function getProduct(ctx, id, db = prisma) {
  return serializeProduct(await loadProduct(db, ctx.businessId, id), canSeeCosts(ctx));
}

// ── Rules shared by create/update ──
async function lockBusiness(tx, businessId) {
  await tx.$queryRaw`SELECT id FROM businesses WHERE id = ${businessId}::uuid FOR NO KEY UPDATE`;
}

/** Enforces the plan's active-product limit. Call with the business row locked. */
async function assertProductLimit(tx, businessId, adding = 1) {
  const ent = await getEntitlements(businessId, tx);
  if (ent.maxActiveProducts === null || ent.maxActiveProducts === undefined) return;
  const used = await tx.product.count({ where: { businessId, isArchived: false, deletedAt: null } });
  if (used + adding > ent.maxActiveProducts) {
    throw planLimit(`${ent.maxActiveProducts} active products`, { limit: ent.maxActiveProducts, used, resource: 'activeProducts', requiredPlan: lowestPlanWith('variants') });
  }
}

async function assertVariantsFeature(tx, businessId) {
  const ent = await getEntitlements(businessId, tx);
  if (!ent.features.variants) throw featureNotInPlan('variants', lowestPlanWith('variants'));
}

/** SKU and barcode must be unique among the business's live variants (also enforced by DB indexes). */
async function assertCodesFree(tx, businessId, entries, exceptVariantId) {
  for (const field of ['sku', 'barcode']) {
    const values = entries.map((e) => e[field]).filter(Boolean);
    const dup = values.find((v, i) => values.indexOf(v) !== i);
    if (dup) throw conflict(`DUPLICATE_${field.toUpperCase()}`, `The ${field} "${dup}" is used twice.`, { field, value: dup });
    if (!values.length) continue;
    const clash = await tx.productVariant.findFirst({
      where: { businessId, deletedAt: null, [field]: { in: values }, ...(exceptVariantId && { id: { not: exceptVariantId } }) },
      select: { [field]: true },
    });
    if (clash) throw conflict(`DUPLICATE_${field.toUpperCase()}`, `Another product already uses the ${field} "${clash[field]}".`, { field, value: clash[field] });
  }
}

function variantData(ctx, productId, v, isDefault) {
  const cost = v.purchaseCost ?? '0';
  return {
    id: v.id ?? newId(),
    businessId: ctx.businessId,
    productId,
    name: v.name,
    attributes: v.attributes ?? {},
    sku: v.sku ?? null,
    barcode: v.barcode ?? null,
    sellingPrice: v.sellingPrice,
    currency: ctx.business.baseCurrency,
    defaultPurchaseCost: cost,
    // Rule (FINANCIAL_RULES §4): the entered cost is the starting average cost.
    avgUnitCost: cost,
    lowStockThreshold: v.lowStockThreshold ?? 0,
    isDefault,
  };
}

async function recordInitialStock(tx, ctx, userId, productId, variant, qty) {
  if (!qty) return;
  await applyMovement(tx, {
    businessId: ctx.businessId,
    variantId: variant.id,
    locationId: await defaultLocationId(tx, ctx.businessId),
    quantity: qty,
    type: 'INITIAL',
    unitCost: variant.avgUnitCost,
    referenceType: 'PRODUCT_CREATE',
    referenceId: productId,
    createdById: userId,
  });
}

// ── Products ──
export async function createProduct(tx, ctx, userId, input, meta) {
  await lockBusiness(tx, ctx.businessId);
  if (input.variants.length > 1) await assertVariantsFeature(tx, ctx.businessId);
  await assertProductLimit(tx, ctx.businessId);
  await assertCatalogRefs(tx, ctx.businessId, input);
  if (input.imageFileId) await assertImageFile(tx, ctx.businessId, input.imageFileId);
  await assertCodesFree(tx, ctx.businessId, input.variants);

  const productId = input.id ?? newId();
  await tx.product.create({
    data: {
      id: productId,
      businessId: ctx.businessId,
      name: input.name,
      description: input.description ?? null,
      categoryId: input.categoryId ?? null,
      supplierId: input.supplierId ?? null,
      imageFileId: input.imageFileId ?? null,
      hasVariants: input.variants.length > 1,
      createdById: userId,
    },
  });
  for (const [i, v] of input.variants.entries()) {
    const variant = await tx.productVariant.create({ data: variantData(ctx, productId, v, i === 0) });
    await recordInitialStock(tx, ctx, userId, productId, variant, v.initialStock);
    await recordChange(tx, ctx.businessId, 'product_variant', variant.id);
  }
  await recordChange(tx, ctx.businessId, 'product', productId);
  const product = await getProduct(ctx, productId, tx);
  await audit({ businessId: ctx.businessId, actorUserId: userId, action: 'product.create', entityType: 'product', entityId: productId, after: { name: product.name, variants: product.variants.length }, meta }, tx);
  return product;
}

export async function updateProduct(ctx, userId, id, { version, ...changes }, meta) {
  return withTransaction(async (tx) => {
    const current = await loadProduct(tx, ctx.businessId, id);
    await assertCatalogRefs(tx, ctx.businessId, changes);
    if (changes.imageFileId) await assertImageFile(tx, ctx.businessId, changes.imageFileId);
    const { count } = await tx.product.updateMany({ where: { id, version }, data: { ...changes, version: { increment: 1 } } });
    if (count !== 1) throw versionConflict(current.version);
    await recordChange(tx, ctx.businessId, 'product', id);
    const after = await getProduct(ctx, id, tx);
    const pick = (p) => ({ name: p.name, description: p.description, categoryId: p.categoryId, supplierId: p.supplierId, imageFileId: p.imageFileId });
    await audit({ businessId: ctx.businessId, actorUserId: userId, action: 'product.update', entityType: 'product', entityId: id, before: pick(current), after: pick(after), meta }, tx);
    return after;
  });
}

export async function setArchived(ctx, userId, id, archived, meta) {
  return withTransaction(async (tx) => {
    await lockBusiness(tx, ctx.businessId);
    const current = await loadProduct(tx, ctx.businessId, id);
    if (current.isArchived === archived) return serializeProduct(current, canSeeCosts(ctx));
    if (!archived) await assertProductLimit(tx, ctx.businessId);
    await tx.product.update({ where: { id }, data: { isArchived: archived, version: { increment: 1 } } });
    await recordChange(tx, ctx.businessId, 'product', id);
    await audit({ businessId: ctx.businessId, actorUserId: userId, action: archived ? 'product.archive' : 'product.unarchive', entityType: 'product', entityId: id, meta }, tx);
    return getProduct(ctx, id, tx);
  });
}

/** True if anything other than the opening stock refers to these variants. */
async function hasHistory(tx, variantIds) {
  if (!variantIds.length) return false;
  const [moves, orderItems, purchaseItems] = await Promise.all([
    tx.stockMovement.count({ where: { variantId: { in: variantIds }, type: { not: 'INITIAL' } } }),
    tx.orderItem.count({ where: { variantId: { in: variantIds } } }),
    tx.purchaseOrderItem.count({ where: { variantId: { in: variantIds } } }),
  ]);
  return moves + orderItems + purchaseItems > 0;
}

/** Deletes a product entered by mistake. Products with sales, purchases or adjustments must be archived. */
export async function deleteProduct(ctx, userId, id, meta) {
  return withTransaction(async (tx) => {
    const current = await loadProduct(tx, ctx.businessId, id);
    const allVariantIds = (await tx.productVariant.findMany({ where: { productId: id }, select: { id: true } })).map((v) => v.id);
    if (await hasHistory(tx, allVariantIds)) {
      throw conflict('HAS_HISTORY', 'This product has sales, purchases or stock changes. Archive it instead.');
    }
    const now = new Date();
    await tx.productVariant.updateMany({ where: { productId: id, deletedAt: null }, data: { deletedAt: now, version: { increment: 1 } } });
    await tx.product.update({ where: { id }, data: { deletedAt: now, version: { increment: 1 } } });
    for (const vid of allVariantIds) await recordChange(tx, ctx.businessId, 'product_variant', vid, 'DELETE');
    await recordChange(tx, ctx.businessId, 'product', id, 'DELETE');
    await audit({ businessId: ctx.businessId, actorUserId: userId, action: 'product.delete', entityType: 'product', entityId: id, before: { name: current.name }, meta }, tx);
    return { id };
  });
}

// ── Variants ──
export async function addVariant(tx, ctx, userId, productId, input, meta) {
  await assertVariantsFeature(tx, ctx.businessId);
  const product = await loadProduct(tx, ctx.businessId, productId);
  if (product.variants.length >= 100) throw ruleViolation('A product can have at most 100 variants.');
  await assertCodesFree(tx, ctx.businessId, [input]);
  const variant = await tx.productVariant.create({ data: variantData(ctx, productId, input, product.variants.length === 0) });
  await recordInitialStock(tx, ctx, userId, productId, variant, input.initialStock);
  await tx.product.update({ where: { id: productId }, data: { hasVariants: true, version: { increment: 1 } } });
  await recordChange(tx, ctx.businessId, 'product_variant', variant.id);
  await recordChange(tx, ctx.businessId, 'product', productId);
  await audit({ businessId: ctx.businessId, actorUserId: userId, action: 'variant.create', entityType: 'product_variant', entityId: variant.id, after: { productId, name: variant.name }, meta }, tx);
  return getProduct(ctx, productId, tx);
}

async function loadVariant(tx, businessId, variantId) {
  const v = await tx.productVariant.findFirst({ where: { id: variantId, businessId, deletedAt: null, product: { deletedAt: null } } });
  if (!v) throw notFound('Variant');
  return v;
}

export async function updateVariant(ctx, userId, variantId, { version, purchaseCost, isArchived, ...changes }, meta) {
  return withTransaction(async (tx) => {
    const current = await loadVariant(tx, ctx.businessId, variantId);
    if (current.version !== version) throw versionConflict(current.version);
    if (changes.sku !== undefined || changes.barcode !== undefined) {
      await assertCodesFree(tx, ctx.businessId, [{ sku: changes.sku ?? null, barcode: changes.barcode ?? null }], variantId);
    }
    const data = { ...changes };
    if (purchaseCost !== undefined) {
      if (!canSeeCosts(ctx)) throw forbidden('Changing costs needs permission to see costs.');
      data.defaultPurchaseCost = purchaseCost;
      // Before any stock has moved there is no history to average, so the entered cost is the average.
      const moved = await tx.stockMovement.count({ where: { variantId } });
      if (moved === 0) data.avgUnitCost = purchaseCost;
    }
    if (isArchived !== undefined && isArchived !== current.isArchived) {
      data.isArchived = isArchived;
      if (isArchived && current.isDefault) {
        const next = await tx.productVariant.findFirst({
          where: { productId: current.productId, deletedAt: null, isArchived: false, id: { not: variantId } },
          orderBy: { createdAt: 'asc' },
        });
        if (!next) throw ruleViolation('A product needs at least one active variant. Archive the product instead.');
        await tx.productVariant.update({ where: { id: variantId }, data: { isDefault: false } });
        await tx.productVariant.update({ where: { id: next.id }, data: { isDefault: true, version: { increment: 1 } } });
        await recordChange(tx, ctx.businessId, 'product_variant', next.id);
      }
    }
    const { count } = await tx.productVariant.updateMany({ where: { id: variantId, version }, data: { ...data, version: { increment: 1 } } });
    if (count !== 1) throw versionConflict(current.version);
    await tx.product.update({ where: { id: current.productId }, data: { version: { increment: 1 } } });
    await recordChange(tx, ctx.businessId, 'product_variant', variantId);
    await recordChange(tx, ctx.businessId, 'product', current.productId);
    const after = await tx.productVariant.findUniqueOrThrow({ where: { id: variantId } });
    const pick = (v) => ({
      name: v.name,
      sku: v.sku,
      barcode: v.barcode,
      sellingPrice: moneyString(v.sellingPrice),
      purchaseCost: unitCostString(v.defaultPurchaseCost),
      lowStockThreshold: v.lowStockThreshold,
      isArchived: v.isArchived,
    });
    await audit({ businessId: ctx.businessId, actorUserId: userId, action: 'variant.update', entityType: 'product_variant', entityId: variantId, before: pick(current), after: pick(after), meta }, tx);
    return getProduct(ctx, current.productId, tx);
  });
}

export async function deleteVariant(ctx, userId, variantId, meta) {
  return withTransaction(async (tx) => {
    const current = await loadVariant(tx, ctx.businessId, variantId);
    if (current.isDefault) throw ruleViolation('The main variant cannot be deleted. Delete or archive the product instead.');
    const moved = await tx.stockMovement.count({ where: { variantId } });
    if (moved || (await hasHistory(tx, [variantId]))) throw conflict('HAS_HISTORY', 'This variant has stock history. Archive it instead.');
    await tx.productVariant.update({ where: { id: variantId }, data: { deletedAt: new Date(), version: { increment: 1 } } });
    const remaining = await tx.productVariant.count({ where: { productId: current.productId, deletedAt: null } });
    await tx.product.update({ where: { id: current.productId }, data: { hasVariants: remaining > 1, version: { increment: 1 } } });
    await recordChange(tx, ctx.businessId, 'product_variant', variantId, 'DELETE');
    await recordChange(tx, ctx.businessId, 'product', current.productId);
    await audit({ businessId: ctx.businessId, actorUserId: userId, action: 'variant.delete', entityType: 'product_variant', entityId: variantId, before: { name: current.name }, meta }, tx);
    return getProduct(ctx, current.productId, tx);
  });
}

/** Barcode scan / SKU entry → the product and the matching variant. */
export async function lookupByCode(ctx, code) {
  const v = await prisma.productVariant.findFirst({
    where: { businessId: ctx.businessId, deletedAt: null, product: { deletedAt: null }, OR: [{ barcode: code }, { sku: code }] },
    orderBy: { barcode: { sort: 'asc', nulls: 'last' } },
    select: { id: true, productId: true },
  });
  if (!v) throw notFound('Product');
  return { product: await getProduct(ctx, v.productId), variantId: v.id };
}

// ── List ──
const SORTS = {
  name: Prisma.sql`lower(p.name)`,
  price: Prisma.sql`ps.min_price`,
  quantity: Prisma.sql`COALESCE(ps.on_hand, 0)`,
  createdAt: Prisma.sql`p.created_at`,
};

const escapeLike = (s) => s.replace(/[\\%_]/g, (c) => `\\${c}`);

/**
 * Lists products with stock status computed in SQL (filtering and sorting by stock happen in the database).
 * Cursor = opaque offset.
 */
export async function listProducts(ctx, query) {
  const { q, categoryId, supplierId, stockStatus, archived, sort, limit, cursor } = query;
  const offset = cursor ? Number(decodeCursor(cursor)?.o ?? 0) : 0;
  const desc = sort.startsWith('-');
  const sortExpr = SORTS[desc ? sort.slice(1) : sort];
  const conditions = [Prisma.sql`p.business_id = ${ctx.businessId}::uuid`, Prisma.sql`p.deleted_at IS NULL`, Prisma.sql`p.is_archived = ${archived}`];
  if (categoryId) conditions.push(Prisma.sql`p.category_id = ${categoryId}::uuid`);
  if (supplierId) conditions.push(Prisma.sql`p.supplier_id = ${supplierId}::uuid`);
  if (q) {
    conditions.push(Prisma.sql`(
      p.name ILIKE ${`%${escapeLike(q)}%`} OR p.name % ${q}
      OR EXISTS (SELECT 1 FROM product_variants sv WHERE sv.product_id = p.id AND sv.deleted_at IS NULL AND (sv.sku = ${q} OR sv.barcode = ${q}))
    )`);
  }
  if (stockStatus?.length) conditions.push(Prisma.sql`status IN (${Prisma.join(stockStatus)})`);

  const rows = await prisma.$queryRaw`
    WITH vs AS (
      SELECT v.id, v.product_id, v.selling_price, v.low_stock_threshold,
             COALESCE(SUM(sl.on_hand), 0)::int AS on_hand,
             COALESCE(SUM(sl.on_hand - sl.reserved), 0)::int AS available
      FROM product_variants v LEFT JOIN stock_levels sl ON sl.variant_id = v.id
      WHERE v.business_id = ${ctx.businessId}::uuid AND v.deleted_at IS NULL AND NOT v.is_archived
      GROUP BY v.id
    ), ps AS (
      SELECT product_id, SUM(on_hand)::int AS on_hand, MIN(selling_price) AS min_price,
             BOOL_AND(available <= 0) AS all_out,
             BOOL_OR(available <= 0 OR (low_stock_threshold > 0 AND available <= low_stock_threshold)) AS any_low
      FROM vs GROUP BY product_id
    ), list AS (
      SELECT p.*, ps.on_hand AS stock_on_hand, ps.min_price,
             CASE WHEN ps.product_id IS NULL OR ps.all_out THEN 'OUT' WHEN ps.any_low THEN 'LOW' ELSE 'IN' END AS status
      FROM products p LEFT JOIN ps ON ps.product_id = p.id
    )
    SELECT p.id FROM list p LEFT JOIN ps ON ps.product_id = p.id
    WHERE ${Prisma.join(conditions, ' AND ')}
    ORDER BY ${sortExpr} ${desc ? Prisma.sql`DESC NULLS LAST` : Prisma.sql`ASC NULLS LAST`}, p.id
    LIMIT ${limit + 1} OFFSET ${offset}`;

  const hasMore = rows.length > limit;
  const ids = rows.slice(0, limit).map((r) => r.id);
  const products = await prisma.product.findMany({ where: { id: { in: ids } }, include: productInclude });
  const byId = new Map(products.map((p) => [p.id, p]));
  const showCosts = canSeeCosts(ctx);
  return {
    items: ids.map((id) => serializeProduct(byId.get(id), showCosts)),
    nextCursor: hasMore ? encodeCursor({ o: offset + limit }) : null,
  };
}
