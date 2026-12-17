// Product categories and suppliers.
import { prisma, withTransaction } from '../db/prisma.js';
import { newId } from '../utils/ids.js';
import { conflict, notFound, versionConflict } from '../utils/errors.js';
import { audit } from './auditService.js';
import { recordChange } from './changeLogService.js';

const iso = (d) => (d ? d.toISOString() : null);

export const serializeCategory = (c, productCount = 0) => ({
  id: c.id,
  name: c.name,
  sortOrder: c.sortOrder,
  productCount,
  version: c.version,
  updatedAt: iso(c.updatedAt),
});

export const serializeSupplier = (s) => ({
  id: s.id,
  name: s.name,
  phone: s.phone,
  email: s.email,
  address: s.address,
  notes: s.notes,
  version: s.version,
  updatedAt: iso(s.updatedAt),
});

// ── Categories ──
async function assertCategoryNameFree(tx, businessId, name, exceptId) {
  const clash = await tx.productCategory.findFirst({
    where: { businessId, deletedAt: null, name: { equals: name, mode: 'insensitive' }, ...(exceptId && { id: { not: exceptId } }) },
    select: { id: true },
  });
  if (clash) throw conflict('DUPLICATE_NAME', 'A category with this name already exists.', { field: 'name' });
}

export async function listCategories(businessId) {
  const [rows, counts] = await Promise.all([
    prisma.productCategory.findMany({ where: { businessId, deletedAt: null }, orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }] }),
    prisma.product.groupBy({ by: ['categoryId'], where: { businessId, deletedAt: null, isArchived: false, categoryId: { not: null } }, _count: true }),
  ]);
  const byId = new Map(counts.map((c) => [c.categoryId, c._count]));
  return rows.map((c) => serializeCategory(c, byId.get(c.id) ?? 0));
}

export async function createCategory(tx, ctx, userId, input) {
  await assertCategoryNameFree(tx, ctx.businessId, input.name);
  const max = await tx.productCategory.aggregate({ where: { businessId: ctx.businessId, deletedAt: null }, _max: { sortOrder: true } });
  const c = await tx.productCategory.create({
    data: { id: input.id ?? newId(), businessId: ctx.businessId, name: input.name, sortOrder: input.sortOrder ?? (max._max.sortOrder ?? -1) + 1 },
  });
  await recordChange(tx, ctx.businessId, 'product_category', c.id);
  return serializeCategory(c);
}

export async function updateCategory(ctx, userId, id, { version, ...changes }) {
  return withTransaction(async (tx) => {
    const current = await tx.productCategory.findFirst({ where: { id, businessId: ctx.businessId, deletedAt: null } });
    if (!current) throw notFound('Category');
    if (changes.name) await assertCategoryNameFree(tx, ctx.businessId, changes.name, id);
    const { count } = await tx.productCategory.updateMany({ where: { id, version }, data: { ...changes, version: { increment: 1 } } });
    if (count !== 1) throw versionConflict(current.version);
    await recordChange(tx, ctx.businessId, 'product_category', id);
    return serializeCategory(await tx.productCategory.findUniqueOrThrow({ where: { id } }));
  });
}

/** Deleting a category keeps its products; they become uncategorised. */
export async function deleteCategory(ctx, userId, id, meta) {
  return withTransaction(async (tx) => {
    const current = await tx.productCategory.findFirst({ where: { id, businessId: ctx.businessId, deletedAt: null } });
    if (!current) throw notFound('Category');
    const moved = await tx.product.updateMany({ where: { businessId: ctx.businessId, categoryId: id }, data: { categoryId: null, version: { increment: 1 } } });
    await tx.productCategory.update({ where: { id }, data: { deletedAt: new Date(), version: { increment: 1 } } });
    await recordChange(tx, ctx.businessId, 'product_category', id, 'DELETE');
    await audit({ businessId: ctx.businessId, actorUserId: userId, action: 'category.delete', entityType: 'product_category', entityId: id, before: serializeCategory(current), after: { productsUncategorised: moved.count }, meta }, tx);
    return { id, productsUncategorised: moved.count };
  });
}

// ── Suppliers ──
export async function listSuppliers(businessId, { q }) {
  const rows = await prisma.supplier.findMany({
    where: { businessId, deletedAt: null, ...(q && { OR: [{ name: { contains: q, mode: 'insensitive' } }, { phone: { contains: q } }] }) },
    orderBy: { name: 'asc' },
  });
  return rows.map(serializeSupplier);
}

export async function getSupplier(businessId, id) {
  const s = await prisma.supplier.findFirst({ where: { id, businessId, deletedAt: null } });
  if (!s) throw notFound('Supplier');
  return serializeSupplier(s);
}

export async function createSupplier(tx, ctx, userId, input) {
  const s = await tx.supplier.create({ data: { ...input, id: input.id ?? newId(), businessId: ctx.businessId } });
  await recordChange(tx, ctx.businessId, 'supplier', s.id);
  return serializeSupplier(s);
}

export async function updateSupplier(ctx, userId, id, { version, ...changes }) {
  return withTransaction(async (tx) => {
    const current = await tx.supplier.findFirst({ where: { id, businessId: ctx.businessId, deletedAt: null } });
    if (!current) throw notFound('Supplier');
    const { count } = await tx.supplier.updateMany({ where: { id, version }, data: { ...changes, version: { increment: 1 } } });
    if (count !== 1) throw versionConflict(current.version);
    await recordChange(tx, ctx.businessId, 'supplier', id);
    return serializeSupplier(await tx.supplier.findUniqueOrThrow({ where: { id } }));
  });
}

/** Soft delete: past purchases keep pointing at the supplier; products lose the link. */
export async function deleteSupplier(ctx, userId, id, meta) {
  return withTransaction(async (tx) => {
    const current = await tx.supplier.findFirst({ where: { id, businessId: ctx.businessId, deletedAt: null } });
    if (!current) throw notFound('Supplier');
    await tx.product.updateMany({ where: { businessId: ctx.businessId, supplierId: id }, data: { supplierId: null, version: { increment: 1 } } });
    await tx.supplier.update({ where: { id }, data: { deletedAt: new Date(), version: { increment: 1 } } });
    await recordChange(tx, ctx.businessId, 'supplier', id, 'DELETE');
    await audit({ businessId: ctx.businessId, actorUserId: userId, action: 'supplier.delete', entityType: 'supplier', entityId: id, before: serializeSupplier(current), meta }, tx);
    return { id };
  });
}

/** Throws 404 unless the category/supplier exists in this business (used by products and purchases). */
export async function assertCatalogRefs(tx, businessId, { categoryId, supplierId }) {
  if (categoryId) {
    const c = await tx.productCategory.findFirst({ where: { id: categoryId, businessId, deletedAt: null }, select: { id: true } });
    if (!c) throw notFound('Category');
  }
  if (supplierId) {
    const s = await tx.supplier.findFirst({ where: { id: supplierId, businessId, deletedAt: null }, select: { id: true } });
    if (!s) throw notFound('Supplier');
  }
}
