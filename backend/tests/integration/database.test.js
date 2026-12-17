// Database-level safeguards (docs/DATABASE.md §5). These hold even if application code has a bug.
import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { ownerWithBusiness } from '../helpers/api.js';
import { prisma } from '../helpers/db.js';

async function catalogue() {
  const { business } = await ownerWithBusiness();
  const location = await prisma.inventoryLocation.findFirstOrThrow({ where: { businessId: business.id } });
  const product = await prisma.product.create({ data: { id: randomUUID(), businessId: business.id, name: 'Perfume A' } });
  const variant = await prisma.productVariant.create({
    data: { id: randomUUID(), businessId: business.id, productId: product.id, name: 'Default', isDefault: true, sellingPrice: '500.00', currency: 'ETB' },
  });
  return { business, location, product, variant };
}

const movement = (c, overrides = {}) => ({
  id: randomUUID(),
  businessId: c.business.id,
  variantId: c.variant.id,
  locationId: c.location.id,
  type: 'INITIAL',
  quantity: 10,
  quantityBefore: 0,
  quantityAfter: 10,
  referenceType: 'PRODUCT_CREATE',
  occurredAt: new Date(),
  ...overrides,
});

describe('stock movement ledger', () => {
  it('is append-only: updates and deletes are refused', async () => {
    const c = await catalogue();
    const m = await prisma.stockMovement.create({ data: movement(c) });
    await expect(prisma.stockMovement.update({ where: { id: m.id }, data: { quantity: 100, quantityAfter: 100 } })).rejects.toThrow(/append-only/);
    await expect(prisma.stockMovement.delete({ where: { id: m.id } })).rejects.toThrow(/append-only/);
  });

  it('enforces quantity arithmetic', async () => {
    const c = await catalogue();
    await expect(prisma.stockMovement.create({ data: movement(c, { quantityAfter: 11 }) })).rejects.toThrow();
    await expect(prisma.stockMovement.create({ data: movement(c, { quantity: 0, quantityAfter: 0 }) })).rejects.toThrow();
  });

  it('deducts an order item at most once', async () => {
    const c = await catalogue();
    const orderItemId = randomUUID();
    const sale = { type: 'SALE', quantity: -1, quantityBefore: 10, quantityAfter: 9, referenceType: 'ORDER_ITEM', referenceId: orderItemId };
    await prisma.stockMovement.create({ data: movement(c, sale) });
    await expect(prisma.stockMovement.create({ data: movement(c, { ...sale, quantityBefore: 9, quantityAfter: 8 }) })).rejects.toThrow();
  });
});

describe('catalogue constraints', () => {
  it('SKU and barcode are unique per business (ignoring deleted variants) but reusable across businesses', async () => {
    const c = await catalogue();
    const base = { businessId: c.business.id, productId: c.product.id, name: 'M', sellingPrice: '1.00', currency: 'ETB' };
    await prisma.productVariant.create({ data: { ...base, id: randomUUID(), sku: 'SKU-1', barcode: '123' } });
    await expect(prisma.productVariant.create({ data: { ...base, id: randomUUID(), sku: 'SKU-1' } })).rejects.toThrow();
    await expect(prisma.productVariant.create({ data: { ...base, id: randomUUID(), barcode: '123' } })).rejects.toThrow();

    const other = await catalogue();
    await prisma.productVariant.create({ data: { businessId: other.business.id, productId: other.product.id, name: 'M', sellingPrice: '1.00', currency: 'ETB', id: randomUUID(), sku: 'SKU-1' } });

    await prisma.productVariant.updateMany({ where: { sku: 'SKU-1', businessId: c.business.id }, data: { deletedAt: new Date() } });
    await prisma.productVariant.create({ data: { ...base, id: randomUUID(), sku: 'SKU-1' } });
  });

  it('rejects negative prices and reserved stock', async () => {
    const c = await catalogue();
    await expect(prisma.productVariant.update({ where: { id: c.variant.id }, data: { sellingPrice: '-1.00' } })).rejects.toThrow();
    await expect(
      prisma.stockLevel.create({ data: { id: randomUUID(), businessId: c.business.id, variantId: c.variant.id, locationId: c.location.id, reserved: -1 } }),
    ).rejects.toThrow();
  });
});

describe('payments ledger', () => {
  async function payment() {
    const { business } = await ownerWithBusiness();
    return prisma.payment.create({
      data: { id: randomUUID(), businessId: business.id, direction: 'IN', purpose: 'CUSTOMER_PAYMENT', amount: '800.00', currency: 'ETB', receivedAt: new Date() },
    });
  }

  it('amounts must be positive', async () => {
    const { business } = await ownerWithBusiness();
    await expect(
      prisma.payment.create({ data: { id: randomUUID(), businessId: business.id, direction: 'IN', purpose: 'CUSTOMER_PAYMENT', amount: '0.00', currency: 'ETB', receivedAt: new Date() } }),
    ).rejects.toThrow();
  });

  it('financial fields are immutable; only voiding is allowed, once', async () => {
    const p = await payment();
    await expect(prisma.payment.update({ where: { id: p.id }, data: { amount: '900.00' } })).rejects.toThrow(/immutable/);
    await expect(prisma.payment.delete({ where: { id: p.id } })).rejects.toThrow(/cannot be deleted/);
    await prisma.payment.update({ where: { id: p.id }, data: { voidedAt: new Date(), voidReason: 'Entered twice' } });
    await expect(prisma.payment.update({ where: { id: p.id }, data: { notes: 'edit after void' } })).rejects.toThrow(/voided/);
  });
});

describe('business membership constraints', () => {
  it('allows exactly one owner per business', async () => {
    const { business } = await ownerWithBusiness();
    const other = await prisma.user.create({ data: { id: randomUUID(), email: `x${Date.now()}@example.test`, passwordHash: 'x', fullName: 'X' } });
    await expect(
      prisma.businessMember.create({ data: { id: randomUUID(), businessId: business.id, userId: other.id, role: 'OWNER', status: 'ACTIVE' } }),
    ).rejects.toThrow();
  });

  it('allows only one current subscription per business', async () => {
    const { business } = await ownerWithBusiness();
    const plan = await prisma.subscriptionPlan.findUniqueOrThrow({ where: { code: 'PRO' } });
    await expect(prisma.subscription.create({ data: { id: randomUUID(), businessId: business.id, planId: plan.id, status: 'ACTIVE' } })).rejects.toThrow();
  });
});
