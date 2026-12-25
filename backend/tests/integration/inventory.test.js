import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { addMember, api, auth, ownerWithBusiness, postIdem } from '../helpers/api.js';
import { prisma } from '../helpers/db.js';

const base = (b) => `/api/v1/businesses/${b.id}`;

async function setup(variant = {}) {
  const { owner, business } = await ownerWithBusiness();
  const res = await postIdem(owner, `${base(business)}/products`, {
    name: 'Perfume A',
    variants: [{ name: 'Default', sellingPrice: '450.00', purchaseCost: '300.0000', ...variant }],
  });
  if (res.status !== 201) throw new Error(JSON.stringify(res.body));
  return { owner, business, product: res.body.data, variantId: res.body.data.variants[0].id };
}
const adjust = (s, body, key) => postIdem(s.owner, `${base(s.business)}/inventory/adjustments`, { variantId: s.variantId, ...body }, key);
const purchase = (s, body, key) => postIdem(s.owner, `${base(s.business)}/purchases`, body, key);

/** Ledger invariant: every level equals the sum of its movements, and each movement chains from the previous one. */
async function expectLedgerConsistent(businessId) {
  const levels = await prisma.stockLevel.findMany({ where: { businessId } });
  for (const l of levels) {
    const moves = await prisma.stockMovement.findMany({ where: { variantId: l.variantId, locationId: l.locationId }, orderBy: [{ createdAt: 'asc' }, { id: 'asc' }] });
    const onHand = moves.filter((m) => m.bucket === 'ON_HAND');
    expect(onHand.reduce((a, m) => a + m.quantity, 0)).toBe(l.onHand);
    expect(moves.filter((m) => m.bucket === 'QUARANTINE').reduce((a, m) => a + m.quantity, 0)).toBe(l.quarantine);
    // Applied under a row lock, so after sorting by before-quantity the chain is unbroken.
    let expected = 0;
    for (const m of [...onHand].sort((a, b) => a.createdAt - b.createdAt || a.quantityBefore - b.quantityBefore)) {
      expect(m.quantityBefore).toBe(expected);
      expected = m.quantityAfter;
    }
  }
}

describe('stock adjustments', () => {
  it('adds, removes and counts stock with reasons, recorded at average cost', async () => {
    const s = await setup({ initialStock: 10 });
    const lost = await adjust(s, { quantityDelta: -2, reason: 'LOST', notes: 'Missing after market day' });
    expect(lost.status).toBe(201);
    expect(lost.body.data.movement).toMatchObject({ type: 'ADJUSTMENT_OUT', quantity: -2, quantityBefore: 10, quantityAfter: 8, reason: 'LOST', unitCost: '300.0000' });
    expect(lost.body.data.stock).toMatchObject({ onHand: 8, available: 8, status: 'IN', stockValue: '2400.00' });

    const damaged = await adjust(s, { quantityDelta: -1, reason: 'DAMAGED' });
    expect(damaged.body.data.movement.type).toBe('DAMAGED');
    const found = await adjust(s, { quantityDelta: 3, reason: 'FOUND' });
    expect(found.body.data.movement).toMatchObject({ type: 'ADJUSTMENT_IN', quantityAfter: 10 });

    const count = await adjust(s, { countedQuantity: 6, reason: 'COUNT_CORRECTION' });
    expect(count.body.data.movement).toMatchObject({ quantity: -4, quantityAfter: 6 });
    const same = await adjust(s, { countedQuantity: 6, reason: 'COUNT_CORRECTION' });
    expect(same.body.data.movement).toBeNull();
    expect(same.body.data.stock.onHand).toBe(6);

    expect(await prisma.auditLog.count({ where: { businessId: s.business.id, action: 'stock.adjust' } })).toBe(4);
    await expectLedgerConsistent(s.business.id);
  });

  it('refuses impossible adjustments', async () => {
    const s = await setup({ initialStock: 2 });
    expect((await adjust(s, { quantityDelta: -3, reason: 'LOST' })).body.error).toMatchObject({ code: 'INSUFFICIENT_STOCK', details: { onHand: 2, requested: 3 } });
    expect((await adjust(s, { quantityDelta: 1, reason: 'DAMAGED' })).status).toBe(422);
    expect((await adjust(s, { quantityDelta: -1, reason: 'FOUND' })).status).toBe(422);
    expect((await adjust(s, { quantityDelta: 0, reason: 'OTHER' })).status).toBe(400);
    expect((await adjust(s, { quantityDelta: 1, countedQuantity: 3, reason: 'OTHER' })).status).toBe(400);
    expect((await adjust(s, { reason: 'OTHER' })).status).toBe(400);
    expect((await adjust(s, { quantityDelta: 1, reason: 'STOLEN' })).status).toBe(400);
  });

  it('applies a retried adjustment once', async () => {
    const s = await setup({ initialStock: 5 });
    const key = randomUUID();
    const results = await Promise.all([1, 2, 3, 4, 5].map(() => adjust(s, { quantityDelta: -1, reason: 'LOST' }, key)));
    expect(new Set(results.map((r) => r.body.data.movement.id)).size).toBe(1);
    const p = await api().get(`${base(s.business)}/products/${s.product.id}`).set(auth(s.owner));
    expect(p.body.data.stock.onHand).toBe(4);
  });
});

describe('purchases (stock in)', () => {
  it('follows the worked example: 10 @ 300 then 10 @ 360 → average 330 (FINANCIAL_RULES §8)', async () => {
    const s = await setup();
    const sup = (await postIdem(s.owner, `${base(s.business)}/suppliers`, { name: 'Merkato Wholesale' })).body.data;
    const cash = (await api().get(`${base(s.business)}/payment-methods`).set(auth(s.owner))).body.data[0];

    const first = await purchase(s, { supplierId: sup.id, items: [{ variantId: s.variantId, quantity: 10, unitCost: '300.0000' }], payment: { amount: '3000.00', paymentMethodId: cash.id } });
    expect(first.status).toBe(201);
    expect(first.body.data).toMatchObject({ poNumber: 'PO-0001', status: 'RECEIVED', supplierName: 'Merkato Wholesale', totalCost: '3000.00', amountPaid: '3000.00', balanceDue: '0.00', currency: 'ETB' });

    const second = await purchase(s, { supplierId: sup.id, items: [{ variantId: s.variantId, quantity: 10, unitCost: '360.0000' }], payment: { amount: '1000.00', paymentMethodId: cash.id } });
    expect(second.body.data).toMatchObject({ poNumber: 'PO-0002', totalCost: '3600.00', amountPaid: '1000.00', balanceDue: '2600.00' });

    const p = (await api().get(`${base(s.business)}/products/${s.product.id}`).set(auth(s.owner))).body.data;
    expect(p.stock.onHand).toBe(20);
    expect(p.variants[0]).toMatchObject({ avgUnitCost: '330.0000', purchaseCost: '360.0000' });

    const payments = await prisma.payment.findMany({ where: { businessId: s.business.id }, orderBy: { createdAt: 'asc' } });
    expect(payments.map((x) => [x.direction, x.purpose, x.amount.toFixed(2), x.supplierId])).toEqual([
      ['OUT', 'SUPPLIER_PAYMENT', '3000.00', sup.id],
      ['OUT', 'SUPPLIER_PAYMENT', '1000.00', sup.id],
    ]);
    // Stock purchases are not operating expenses (FINANCIAL_RULES §4).
    expect(await prisma.expense.count({ where: { businessId: s.business.id } })).toBe(0);

    const val = await api().get(`${base(s.business)}/inventory/valuation`).set(auth(s.owner));
    expect(val.body.data).toMatchObject({ currency: 'ETB', totalUnits: 20, stockValue: '6600.00', variantsWithStock: 1 });

    const list = await api().get(`${base(s.business)}/purchases?supplierId=${sup.id}`).set(auth(s.owner));
    expect(list.body.data.map((x) => x.poNumber)).toEqual(['PO-0002', 'PO-0001']);
    const one = await api().get(`${base(s.business)}/purchases/${first.body.data.id}`).set(auth(s.owner));
    expect(one.body.data.items).toEqual([expect.objectContaining({ productName: 'Perfume A', quantity: 10, unitCost: '300.0000', lineTotal: '3000.00' })]);
    await expectLedgerConsistent(s.business.id);
  });

  it('starts the average again from the new cost when nothing is on hand', async () => {
    const s = await setup({ purchaseCost: '0' });
    const res = await purchase(s, { items: [{ variantId: s.variantId, quantity: 3, unitCost: '123.4567' }] });
    expect(res.body.data).toMatchObject({ totalCost: '370.37', amountPaid: '0.00', balanceDue: '370.37', supplierId: null });
    const p = (await api().get(`${base(s.business)}/products/${s.product.id}`).set(auth(s.owner))).body.data;
    expect(p.variants[0].avgUnitCost).toBe('123.4567');
  });

  it('rounds the weighted average to 4 decimals', async () => {
    const s = await setup({ initialStock: 3, purchaseCost: '100.0000' });
    await purchase(s, { items: [{ variantId: s.variantId, quantity: 4, unitCost: '101.0000' }] });
    const p = (await api().get(`${base(s.business)}/products/${s.product.id}`).set(auth(s.owner))).body.data;
    expect(p.variants[0].avgUnitCost).toBe('100.5714'); // (300 + 404) / 7 = 100.571428…
  });

  it('handles several lines, including the same variant twice', async () => {
    const s = await setup({ initialStock: 0 });
    const other = (await postIdem(s.owner, `${base(s.business)}/products`, { name: 'Lotion', variants: [{ name: 'Default', sellingPrice: '200.00' }] })).body.data.variants[0].id;
    const res = await purchase(s, {
      items: [
        { variantId: s.variantId, quantity: 2, unitCost: '100.0000' },
        { variantId: other, quantity: 5, unitCost: '50.5000' },
        { variantId: s.variantId, quantity: 2, unitCost: '200.0000' },
      ],
    });
    expect(res.body.data.totalCost).toBe('852.50');
    const p = (await api().get(`${base(s.business)}/products/${s.product.id}`).set(auth(s.owner))).body.data;
    expect(p.variants[0]).toMatchObject({ avgUnitCost: '150.0000', stock: expect.objectContaining({ onHand: 4 }) });
  });

  it('rejects overpayment, foreign references and empty purchases — atomically', async () => {
    const s = await setup();
    const other = await ownerWithBusiness();
    const foreignMethod = (await api().get(`${base(other.business)}/payment-methods`).set(auth(other.owner))).body.data[0];
    const cash = (await api().get(`${base(s.business)}/payment-methods`).set(auth(s.owner))).body.data[0];
    const item = { variantId: s.variantId, quantity: 1, unitCost: '10.0000' };
    expect((await purchase(s, { items: [item], payment: { amount: '10.01', paymentMethodId: cash.id } })).status).toBe(422);
    expect((await purchase(s, { items: [item], payment: { amount: '5.00', paymentMethodId: foreignMethod.id } })).status).toBe(404);
    expect((await purchase(s, { items: [] })).status).toBe(400);
    expect((await purchase(s, { items: [{ ...item, quantity: 0 }] })).status).toBe(400);
    expect((await purchase(s, { items: [item, { variantId: randomUUID(), quantity: 1, unitCost: '1.0000' }] })).status).toBe(404);
    expect(await prisma.purchaseOrder.count({ where: { businessId: s.business.id } })).toBe(0);
    expect(await prisma.stockMovement.count({ where: { businessId: s.business.id } })).toBe(0);
  });
});

describe('history, levels and low stock', () => {
  it('lists movements newest first with who did it, paged', async () => {
    const s = await setup({ initialStock: 10 });
    for (let i = 0; i < 3; i++) await adjust(s, { quantityDelta: -1, reason: 'LOST' });
    const page1 = await api().get(`${base(s.business)}/variants/${s.variantId}/movements?limit=2`).set(auth(s.owner));
    expect(page1.body.data.map((m) => m.quantityAfter)).toEqual([7, 8]);
    expect(page1.body.data[0]).toMatchObject({ createdByName: 'Test Seller', reason: 'LOST' });
    const page2 = await api().get(`${base(s.business)}/variants/${s.variantId}/movements?limit=2&cursor=${page1.body.meta.nextCursor}`).set(auth(s.owner));
    expect(page2.body.data.map((m) => [m.type, m.quantityAfter])).toEqual([['ADJUSTMENT_OUT', 9], ['INITIAL', 10]]);
    expect(page2.body.meta.nextCursor).toBeNull();
  });

  it('reports low and out-of-stock variants, lowest first', async () => {
    const s = await setup({ initialStock: 10, lowStockThreshold: 3 });
    const mk = async (name, stock, threshold) =>
      postIdem(s.owner, `${base(s.business)}/products`, { name, variants: [{ name: 'Default', sellingPrice: '1.00', initialStock: stock, lowStockThreshold: threshold }] });
    await mk('Almost gone', 2, 5);
    await mk('Gone', 0, 0);
    await mk('Plenty', 50, 5);
    const low = await api().get(`${base(s.business)}/inventory/low-stock`).set(auth(s.owner));
    expect(low.body.data.map((r) => [r.productName, r.status, r.available])).toEqual([
      ['Gone', 'OUT', 0],
      ['Almost gone', 'LOW', 2],
    ]);
    await adjust(s, { quantityDelta: -7, reason: 'LOST' });
    const after = await api().get(`${base(s.business)}/inventory?stockStatus=low`).set(auth(s.owner));
    expect(after.body.data.map((r) => r.productName)).toEqual(['Almost gone', 'Perfume A']);
  });
});

describe('ledger invariant under concurrency', () => {
  it('keeps levels equal to the ledger with many simultaneous purchases and adjustments', async () => {
    const s = await setup({ initialStock: 50 });
    const second = (await postIdem(s.owner, `${base(s.business)}/products`, { name: 'Lotion', variants: [{ name: 'Default', sellingPrice: '1.00', initialStock: 50 }] })).body.data.variants[0].id;
    const manager = await addMember(s.business.id, 'MANAGER');
    const ops = [];
    for (let i = 0; i < 30; i++) {
      const who = i % 2 ? s.owner : manager;
      if (i % 3 === 0) {
        // Opposite line order on purpose: must not deadlock.
        const items = [
          { variantId: s.variantId, quantity: 2, unitCost: '310.0000' },
          { variantId: second, quantity: 1, unitCost: '20.0000' },
        ];
        ops.push(postIdem(who, `${base(s.business)}/purchases`, { items: i % 2 ? items : items.reverse() }));
      } else {
        ops.push(postIdem(who, `${base(s.business)}/inventory/adjustments`, { variantId: i % 4 ? s.variantId : second, quantityDelta: i % 5 ? -1 : 2, reason: i % 5 ? 'LOST' : 'FOUND' }));
      }
    }
    const results = await Promise.all(ops);
    const statuses = results.map((r) => r.status);
    expect(statuses.every((x) => x === 201 || x === 503), JSON.stringify(statuses)).toBe(true);
    expect(statuses.filter((x) => x === 201).length).toBeGreaterThanOrEqual(28);
    await expectLedgerConsistent(s.business.id);

    const pos = await prisma.purchaseOrder.findMany({ where: { businessId: s.business.id }, select: { poNumber: true } });
    expect(new Set(pos.map((p) => p.poNumber)).size).toBe(pos.length);
  });
});

describe('product images', () => {
  // Smallest valid PNG (1×1 transparent).
  const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=', 'base64');
  const upload = (s, who, body, type = 'image/png') => api().post(`${base(s.business)}/files/product-images`).set(auth(who)).set('Content-Type', type).send(body);

  it('uploads, attaches and downloads a product image', async () => {
    const s = await setup();
    const up = await upload(s, s.owner, png);
    expect(up.status).toBe(201);
    expect(up.body.data).toMatchObject({ purpose: 'PRODUCT_IMAGE', mimeType: 'image/png', sizeBytes: png.length });
    const attach = await api().patch(`${base(s.business)}/products/${s.product.id}`).set(auth(s.owner)).send({ version: 1, imageFileId: up.body.data.id });
    expect(attach.body.data.imageFileId).toBe(up.body.data.id);

    const staff = await addMember(s.business.id, 'STAFF');
    const dl = await api().get(`${base(s.business)}/files/${up.body.data.id}`).set(auth(staff)).buffer(true).parse((res, cb) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => cb(null, Buffer.concat(chunks)));
    });
    expect(dl.status).toBe(200);
    expect(dl.headers['content-type']).toBe('image/png');
    expect(Buffer.compare(dl.body, png)).toBe(0);
  });

  it('checks the real file type, size, permission and business', async () => {
    const s = await setup();
    const other = await ownerWithBusiness();
    expect((await upload(s, s.owner, Buffer.from('<?php echo 1; ?>'), 'image/png')).body.error.code).toBe('UNSUPPORTED_FILE_TYPE');
    expect((await upload(s, s.owner, Buffer.from('hello'), 'text/plain')).body.error.code).toBe('EMPTY_FILE');
    expect((await upload(s, s.owner, Buffer.alloc(6 * 1024 * 1024, 0xff), 'image/jpeg')).status).toBe(413);
    const staff = await addMember(s.business.id, 'STAFF');
    expect((await upload(s, staff, png)).status).toBe(403);
    expect((await api().post(`${base(s.business)}/files/product-images`).set('Content-Type', 'image/png').send(png)).status).toBe(401);

    const foreign = (await api().post(`${base(other.business)}/files/product-images`).set(auth(other.owner)).set('Content-Type', 'image/png').send(png)).body.data;
    expect((await api().get(`${base(s.business)}/files/${foreign.id}`).set(auth(s.owner))).status).toBe(404);
    const attach = await api().patch(`${base(s.business)}/products/${s.product.id}`).set(auth(s.owner)).send({ version: 1, imageFileId: foreign.id });
    expect(attach.status).toBe(404);
  });
});

describe('movement summary', () => {
  const summary = (s, query = '', who = s.owner) => api().get(`${base(s.business)}/inventory/movement-summary${query}`).set(auth(who));

  it('totals units added and removed per day, with quiet days as zero and today last', async () => {
    const s = await setup({ initialStock: 10 });
    await adjust(s, { quantityDelta: -3, reason: 'LOST' });
    await adjust(s, { quantityDelta: 2, reason: 'FOUND' });
    await adjust(s, { quantityDelta: -1, reason: 'DAMAGED', occurredAt: new Date(Date.now() - 2 * 86_400_000).toISOString() });
    await adjust(s, { quantityDelta: -1, reason: 'LOST', occurredAt: new Date(Date.now() - 40 * 86_400_000).toISOString() });

    const res = await summary(s, '?days=7');
    expect(res.status).toBe(200);
    const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Africa/Addis_Ababa' }).format(new Date());
    expect(res.body.data.timezone).toBe('Africa/Addis_Ababa');
    expect(res.body.data.days).toHaveLength(7);
    expect(res.body.data.days.at(-1)).toEqual({ date: today, added: 2, removed: 3 });
    expect(res.body.data.days.at(-3)).toMatchObject({ added: 0, removed: 1 });
    expect(res.body.data.days.at(-2)).toMatchObject({ added: 0, removed: 0 });
    expect((await summary(s)).body.data.days).toHaveLength(30);
  });

  it('uses the business day, not the UTC day', async () => {
    const s = await setup();
    // 22:30 UTC is already the next day in Addis Ababa (UTC+3).
    const utcDay = new Date(Date.now() - 3 * 86_400_000).toISOString().slice(0, 10);
    const nextDay = new Date(Date.parse(utcDay) + 86_400_000).toISOString().slice(0, 10);
    await adjust(s, { quantityDelta: 4, reason: 'FOUND', occurredAt: `${utcDay}T22:30:00.000Z` });
    const { days } = (await summary(s, '?days=7')).body.data;
    expect(days.filter((d) => d.added > 0)).toEqual([{ date: nextDay, added: 4, removed: 0 }]);
  });

  it('leaves out opening stock, transfers and other businesses, and staff may read it', async () => {
    const s = await setup({ initialStock: 5 });
    await adjust(s, { quantityDelta: 1, reason: 'FOUND' });
    await adjust(await setup({ initialStock: 50 }), { quantityDelta: 7, reason: 'FOUND' });
    const { locationId } = await prisma.stockLevel.findFirstOrThrow({ where: { variantId: s.variantId } });
    await prisma.stockMovement.create({
      data: { id: randomUUID(), businessId: s.business.id, variantId: s.variantId, locationId, type: 'TRANSFER_OUT', quantity: -2, quantityBefore: 6, quantityAfter: 4, referenceType: 'ADJUSTMENT', occurredAt: new Date() },
    });
    const staff = await addMember(s.business.id, 'STAFF');
    const res = await summary(s, '?days=1', staff);
    expect(res.body.data.days).toEqual([expect.objectContaining({ added: 1, removed: 0 })]);
  });

  it('rejects an unreasonable range', async () => {
    const s = await setup();
    expect((await summary(s, '?days=0')).status).toBe(400);
    expect((await summary(s, '?days=1000')).status).toBe(400);
  });
});
