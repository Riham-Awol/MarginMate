import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { addMember, api, auth, ownerWithBusiness, postIdem, setPlan } from '../helpers/api.js';
import { prisma } from '../helpers/db.js';

const base = (b) => `/api/v1/businesses/${b.id}`;
const simple = (overrides = {}, variant = {}) => ({
  name: 'Perfume A',
  variants: [{ name: 'Default', sellingPrice: '450.00', purchaseCost: '300.0000', ...variant }],
  ...overrides,
});
const createProduct = (owner, b, body) => postIdem(owner, `${base(b)}/products`, body);

describe('products', () => {
  it('creates a simple product with opening stock at the entered cost', async () => {
    const { owner, business } = await ownerWithBusiness();
    const res = await createProduct(owner, business, simple({}, { initialStock: 10, sku: 'PA-1', barcode: '6291041500213', lowStockThreshold: 3 }));
    expect(res.status).toBe(201);
    const p = res.body.data;
    expect(p).toMatchObject({ name: 'Perfume A', hasVariants: false, isArchived: false, priceRange: { min: '450.00', max: '450.00' } });
    expect(p.stock).toEqual({ onHand: 10, reserved: 0, available: 10, quarantine: 0, status: 'IN' });
    expect(p.variants[0]).toMatchObject({ isDefault: true, currency: 'ETB', sellingPrice: '450.00', purchaseCost: '300.0000', avgUnitCost: '300.0000', sku: 'PA-1' });

    const moves = await prisma.stockMovement.findMany({ where: { variantId: p.variants[0].id } });
    expect(moves).toHaveLength(1);
    expect(moves[0]).toMatchObject({ type: 'INITIAL', quantity: 10, quantityBefore: 0, quantityAfter: 10, referenceType: 'PRODUCT_CREATE', referenceId: p.id });
    expect(moves[0].unitCost.toFixed(4)).toBe('300.0000');
    expect(await prisma.auditLog.count({ where: { entityId: p.id, action: 'product.create' } })).toBe(1);
    expect(await prisma.changeLog.count({ where: { businessId: business.id, entityType: 'product', entityId: p.id } })).toBe(1);
    // Opening stock is not a purchase: no cash-out recorded.
    expect(await prisma.payment.count({ where: { businessId: business.id } })).toBe(0);

    const got = await api().get(`${base(business)}/products/${p.id}`).set(auth(owner));
    expect(got.body.data).toEqual(p);
  });

  it('validates money as decimal strings and rejects unknown fields', async () => {
    const { owner, business } = await ownerWithBusiness();
    for (const bad of [
      simple({}, { sellingPrice: 450 }),
      simple({}, { sellingPrice: '-1.00' }),
      simple({}, { sellingPrice: '1.005' }),
      simple({}, { purchaseCost: '1.00001' }),
      simple({}, { initialStock: 1.5 }),
      simple({ variants: [] }),
      simple({ price: '1.00' }),
    ]) {
      const res = await createProduct(owner, business, bad);
      expect(res.status, JSON.stringify(bad)).toBe(400);
    }
    const noKey = await api().post(`${base(business)}/products`).set(auth(owner)).send(simple());
    expect(noKey.status).toBe(400);
  });

  it('is idempotent: a retried create returns the same product once', async () => {
    const { owner, business } = await ownerWithBusiness();
    const key = randomUUID();
    const body = simple({}, { initialStock: 5 });
    const results = await Promise.all([1, 2, 3, 4].map(() => postIdem(owner, `${base(business)}/products`, body, key)));
    const ids = new Set(results.map((r) => r.body.data.id));
    expect(ids.size).toBe(1);
    expect(await prisma.product.count({ where: { businessId: business.id } })).toBe(1);
    expect(await prisma.stockMovement.count({ where: { businessId: business.id } })).toBe(1);
  });

  it('gates variants behind the plan and supports them on Pro', async () => {
    const { owner, business } = await ownerWithBusiness();
    const two = simple({ name: 'T-shirt' }, {});
    two.variants = [
      { name: 'S', sellingPrice: '300.00', purchaseCost: '150.0000', attributes: { size: 'S' } },
      { name: 'M', sellingPrice: '320.00', purchaseCost: '150.0000', attributes: { size: 'M' } },
    ];
    const denied = await createProduct(owner, business, two);
    expect(denied.status).toBe(403);
    expect(denied.body.error).toMatchObject({ code: 'FEATURE_NOT_IN_PLAN', details: { feature: 'variants', requiredPlan: 'PRO' } });

    const single = await createProduct(owner, business, simple({ name: 'Cap' }));
    const addDenied = await postIdem(owner, `${base(business)}/products/${single.body.data.id}/variants`, { name: 'Blue', sellingPrice: '1.00' });
    expect(addDenied.body.error.code).toBe('FEATURE_NOT_IN_PLAN');

    await setPlan(business.id, 'PRO');
    const ok = await createProduct(owner, business, two);
    expect(ok.status).toBe(201);
    expect(ok.body.data).toMatchObject({ hasVariants: true, priceRange: { min: '300.00', max: '320.00' } });
    expect(ok.body.data.variants.map((v) => [v.name, v.isDefault])).toEqual([['S', true], ['M', false]]);

    const added = await postIdem(owner, `${base(business)}/products/${single.body.data.id}/variants`, { name: 'Blue', sellingPrice: '1.00', initialStock: 2 });
    expect(added.status).toBe(201);
    expect(added.body.data.hasVariants).toBe(true);
    expect(added.body.data.stock.onHand).toBe(2);
  });

  it('enforces the Free active-product limit, race-safely; archiving frees a slot', async () => {
    const { owner, business } = await ownerWithBusiness();
    const ids = [];
    for (let i = 0; i < 28; i++) ids.push((await createProduct(owner, business, simple({ name: `P${i}` }))).body.data.id);
    // 5 concurrent creates for the last 2 slots: exactly 2 succeed.
    const results = await Promise.all([0, 1, 2, 3, 4].map((i) => createProduct(owner, business, simple({ name: `race${i}` }))));
    expect(results.map((r) => r.status).sort()).toEqual([201, 201, 403, 403, 403]);
    const denied = results.find((r) => r.status !== 201);
    expect(denied.body.error).toMatchObject({ code: 'PLAN_LIMIT_REACHED', details: { limit: 30, used: 30, resource: 'activeProducts' } });

    const archive = await api().post(`${base(business)}/products/${ids[0]}/archive`).set(auth(owner));
    expect(archive.body.data.isArchived).toBe(true);
    expect((await createProduct(owner, business, simple({ name: 'after archive' }))).status).toBe(201);
    const unarchive = await api().post(`${base(business)}/products/${ids[0]}/unarchive`).set(auth(owner));
    expect(unarchive.body.error.code).toBe('PLAN_LIMIT_REACHED');

    const ent = await api().get(`${base(business)}/entitlements`).set(auth(owner));
    expect(ent.body.data.usage.activeProducts).toBe(30);
  });

  it('keeps SKU and barcode unique per business (reusable after delete, free across businesses)', async () => {
    const a = await ownerWithBusiness();
    const b = await ownerWithBusiness();
    const first = await createProduct(a.owner, a.business, simple({}, { sku: 'SKU-1', barcode: '111' }));
    const dupSku = await createProduct(a.owner, a.business, simple({ name: 'B' }, { sku: 'SKU-1' }));
    expect(dupSku.status).toBe(409);
    expect(dupSku.body.error).toMatchObject({ code: 'DUPLICATE_SKU', details: { field: 'sku', value: 'SKU-1' } });
    expect((await createProduct(a.owner, a.business, simple({ name: 'C' }, { barcode: '111' }))).body.error.code).toBe('DUPLICATE_BARCODE');
    expect((await createProduct(b.owner, b.business, simple({}, { sku: 'SKU-1', barcode: '111' }))).status).toBe(201);

    const del = await api().delete(`${base(a.business)}/products/${first.body.data.id}`).set(auth(a.owner));
    expect(del.status).toBe(200);
    expect((await createProduct(a.owner, a.business, simple({ name: 'D' }, { sku: 'SKU-1', barcode: '111' }))).status).toBe(201);
  });

  it('lists with search, stock filters, sorting and pagination', async () => {
    const { owner, business } = await ownerWithBusiness();
    await createProduct(owner, business, simple({ name: 'Rose Perfume' }, { sellingPrice: '900.00', initialStock: 20, sku: 'ROSE' }));
    await createProduct(owner, business, simple({ name: 'Oud Perfume' }, { sellingPrice: '1500.00', initialStock: 2, lowStockThreshold: 5 }));
    await createProduct(owner, business, simple({ name: 'Lipstick' }, { sellingPrice: '250.00' }));
    const list = (q) => api().get(`${base(business)}/products?${q}`).set(auth(owner));

    expect((await list('')).body.data.map((p) => p.name)).toEqual(['Lipstick', 'Oud Perfume', 'Rose Perfume']);
    expect((await list('q=perf')).body.data.map((p) => p.name)).toEqual(['Oud Perfume', 'Rose Perfume']);
    expect((await list('q=Perfum')).body.data).toHaveLength(2);
    expect((await list('q=ROSE')).body.data.map((p) => p.name)).toEqual(['Rose Perfume']);
    expect((await list('q=50%25_')).body.data).toEqual([]); // LIKE wildcards are escaped
    expect((await list('stockStatus=out')).body.data.map((p) => p.name)).toEqual(['Lipstick']);
    expect((await list('stockStatus=low,out')).body.data.map((p) => p.name)).toEqual(['Lipstick', 'Oud Perfume']);
    expect((await list('sort=-price')).body.data.map((p) => p.name)).toEqual(['Oud Perfume', 'Rose Perfume', 'Lipstick']);
    expect((await list('sort=-quantity')).body.data.map((p) => p.name)).toEqual(['Rose Perfume', 'Oud Perfume', 'Lipstick']);

    const page1 = await list('limit=2');
    expect(page1.body.data).toHaveLength(2);
    const page2 = await list(`limit=2&cursor=${page1.body.meta.nextCursor}`);
    expect(page2.body.data.map((p) => p.name)).toEqual(['Rose Perfume']);
    expect(page2.body.meta.nextCursor).toBeNull();
    expect((await list('stockStatus=bogus')).status).toBe(400);
  });

  it('updates details with optimistic concurrency and audits price changes', async () => {
    const { owner, business } = await ownerWithBusiness();
    const p = (await createProduct(owner, business, simple())).body.data;
    const ok = await api().patch(`${base(business)}/products/${p.id}`).set(auth(owner)).send({ version: 1, name: 'Perfume A+', description: 'Long lasting' });
    expect(ok.body.data).toMatchObject({ name: 'Perfume A+', version: 2 });
    const stale = await api().patch(`${base(business)}/products/${p.id}`).set(auth(owner)).send({ version: 1, name: 'x' });
    expect(stale.body.error).toMatchObject({ code: 'VERSION_CONFLICT', details: { currentVersion: 2 } });

    const v = p.variants[0];
    const price = await api().patch(`${base(business)}/variants/${v.id}`).set(auth(owner)).send({ version: v.version, sellingPrice: '480.00', purchaseCost: '310.0000' });
    expect(price.body.data.variants[0]).toMatchObject({ sellingPrice: '480.00', purchaseCost: '310.0000', avgUnitCost: '310.0000' });
    const log = await prisma.auditLog.findFirst({ where: { entityId: v.id, action: 'variant.update' } });
    expect(log.before).toMatchObject({ sellingPrice: '450.00' });
    expect(log.after).toMatchObject({ sellingPrice: '480.00' });
  });

  it('does not rewrite average cost once stock has moved', async () => {
    const { owner, business } = await ownerWithBusiness();
    const p = (await createProduct(owner, business, simple({}, { initialStock: 4 }))).body.data;
    const v = p.variants[0];
    const res = await api().patch(`${base(business)}/variants/${v.id}`).set(auth(owner)).send({ version: v.version, purchaseCost: '999.0000' });
    expect(res.body.data.variants[0]).toMatchObject({ purchaseCost: '999.0000', avgUnitCost: '300.0000' });
  });

  it('deletes products entered by mistake but not ones with history', async () => {
    const { owner, business } = await ownerWithBusiness();
    const p = (await createProduct(owner, business, simple({}, { initialStock: 3 }))).body.data;
    await postIdem(owner, `${base(business)}/inventory/adjustments`, { variantId: p.variants[0].id, quantityDelta: -1, reason: 'LOST' });
    const res = await api().delete(`${base(business)}/products/${p.id}`).set(auth(owner));
    expect(res.status).toBe(409);
    expect(res.body.error.code).toBe('HAS_HISTORY');
    expect((await api().get(`${base(business)}/products/${p.id}`).set(auth(owner))).status).toBe(200);
  });

  it('manages variants: archive moves the default, last one cannot go, delete only without history', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'PRO');
    const body = simple({ name: 'Shirt' });
    body.variants = [
      { name: 'S', sellingPrice: '1.00' },
      { name: 'M', sellingPrice: '1.00' },
      { name: 'L', sellingPrice: '1.00', initialStock: 1 },
    ];
    const p = (await createProduct(owner, business, body)).body.data;
    const [s, m, l] = p.variants;
    const archived = await api().patch(`${base(business)}/variants/${s.id}`).set(auth(owner)).send({ version: s.version, isArchived: true });
    expect(archived.body.data.variants.find((v) => v.isDefault).name).toBe('M');
    expect((await api().delete(`${base(business)}/variants/${l.id}`).set(auth(owner))).body.error.code).toBe('HAS_HISTORY');
    const mNow = archived.body.data.variants.find((v) => v.id === m.id);
    expect((await api().delete(`${base(business)}/variants/${m.id}`).set(auth(owner))).status).toBe(422); // default
    const lNow = archived.body.data.variants.find((v) => v.id === l.id);
    await api().patch(`${base(business)}/variants/${m.id}`).set(auth(owner)).send({ version: mNow.version, isArchived: true });
    const last = await api().patch(`${base(business)}/variants/${l.id}`).set(auth(owner)).send({ version: lNow.version + 1, isArchived: true });
    expect(last.status).toBe(422);
  });

  it('finds a product by barcode or SKU within the business only', async () => {
    const a = await ownerWithBusiness();
    const b = await ownerWithBusiness();
    const p = (await createProduct(a.owner, a.business, simple({}, { sku: 'AB-1', barcode: '5901234123457' }))).body.data;
    const byBarcode = await api().get(`${base(a.business)}/variants/lookup?code=5901234123457`).set(auth(a.owner));
    expect(byBarcode.body.data).toMatchObject({ variantId: p.variants[0].id, product: { id: p.id } });
    expect((await api().get(`${base(a.business)}/variants/lookup?code=AB-1`).set(auth(a.owner))).body.data.variantId).toBe(p.variants[0].id);
    expect((await api().get(`${base(b.business)}/variants/lookup?code=AB-1`).set(auth(b.owner))).status).toBe(404);
  });
});

describe('categories and suppliers', () => {
  it('creates, counts, renames and deletes categories (products become uncategorised)', async () => {
    const { owner, business } = await ownerWithBusiness();
    const cat = (await postIdem(owner, `${base(business)}/categories`, { name: 'Perfumes' })).body.data;
    expect((await postIdem(owner, `${base(business)}/categories`, { name: 'perfumes' })).body.error.code).toBe('DUPLICATE_NAME');
    const p = (await createProduct(owner, business, simple({ categoryId: cat.id }))).body.data;
    expect(p).toMatchObject({ categoryId: cat.id, categoryName: 'Perfumes' });
    expect((await api().get(`${base(business)}/categories`).set(auth(owner))).body.data).toEqual([expect.objectContaining({ name: 'Perfumes', productCount: 1 })]);
    expect((await api().get(`${base(business)}/products?categoryId=${cat.id}`).set(auth(owner))).body.data).toHaveLength(1);

    const del = await api().delete(`${base(business)}/categories/${cat.id}`).set(auth(owner));
    expect(del.body.data.productsUncategorised).toBe(1);
    expect((await api().get(`${base(business)}/products/${p.id}`).set(auth(owner))).body.data.categoryId).toBeNull();
  });

  it('manages suppliers and refuses references to another business', async () => {
    const a = await ownerWithBusiness();
    const b = await ownerWithBusiness();
    const sup = (await postIdem(a.owner, `${base(a.business)}/suppliers`, { name: 'Merkato Wholesale', phone: '+251 911 000 111' })).body.data;
    expect(sup).toMatchObject({ name: 'Merkato Wholesale', phone: '+251 911 000 111', version: 1 });
    const upd = await api().patch(`${base(a.business)}/suppliers/${sup.id}`).set(auth(a.owner)).send({ version: 1, notes: 'Pays on delivery' });
    expect(upd.body.data).toMatchObject({ notes: 'Pays on delivery', version: 2 });
    expect((await api().get(`${base(a.business)}/suppliers?q=merk`).set(auth(a.owner))).body.data).toHaveLength(1);

    const foreignCat = (await postIdem(b.owner, `${base(b.business)}/categories`, { name: 'X' })).body.data;
    expect((await createProduct(a.owner, a.business, simple({ categoryId: foreignCat.id }))).status).toBe(404);
    expect((await createProduct(b.owner, b.business, simple({ supplierId: sup.id }))).status).toBe(404);
    expect((await api().get(`${base(b.business)}/suppliers/${sup.id}`).set(auth(b.owner))).status).toBe(404);

    const p = (await createProduct(a.owner, a.business, simple({ supplierId: sup.id }))).body.data;
    expect(p.supplierName).toBe('Merkato Wholesale');
    await api().delete(`${base(a.business)}/suppliers/${sup.id}`).set(auth(a.owner));
    expect((await api().get(`${base(a.business)}/products/${p.id}`).set(auth(a.owner))).body.data.supplierId).toBeNull();
  });
});

describe('roles and isolation', () => {
  it('staff can browse products without costs but cannot change the catalogue or stock', async () => {
    const { owner, business } = await ownerWithBusiness();
    const p = (await createProduct(owner, business, simple({}, { initialStock: 5 }))).body.data;
    const staff = await addMember(business.id, 'STAFF');

    const seen = await api().get(`${base(business)}/products/${p.id}`).set(auth(staff));
    expect(seen.status).toBe(200);
    expect(seen.body.data.variants[0]).not.toHaveProperty('purchaseCost');
    expect(seen.body.data.variants[0]).not.toHaveProperty('avgUnitCost');
    const history = await api().get(`${base(business)}/variants/${p.variants[0].id}/movements`).set(auth(staff));
    expect(history.body.data[0]).not.toHaveProperty('unitCost');
    const inv = await api().get(`${base(business)}/inventory`).set(auth(staff));
    expect(inv.body.data[0]).not.toHaveProperty('stockValue');

    expect((await createProduct(staff, business, simple({ name: 'x' }))).status).toBe(403);
    expect((await postIdem(staff, `${base(business)}/inventory/adjustments`, { variantId: p.variants[0].id, quantityDelta: 1, reason: 'FOUND' })).status).toBe(403);
    expect((await api().get(`${base(business)}/inventory/valuation`).set(auth(staff))).status).toBe(403);
    expect((await api().get(`${base(business)}/purchases`).set(auth(staff))).status).toBe(403);
  });

  it('managers can manage products, stock and purchases', async () => {
    const { owner, business } = await ownerWithBusiness();
    const manager = await addMember(business.id, 'MANAGER');
    const p = await createProduct(manager, business, simple({}, { initialStock: 1 }));
    expect(p.status).toBe(201);
    const pur = await postIdem(manager, `${base(business)}/purchases`, { items: [{ variantId: p.body.data.variants[0].id, quantity: 1, unitCost: '300.0000' }] });
    expect(pur.status).toBe(201);
    expect(owner).toBeTruthy();
  });

  it("returns 404 for another business's products, variants and files", async () => {
    const a = await ownerWithBusiness();
    const b = await ownerWithBusiness();
    const p = (await createProduct(a.owner, a.business, simple({}, { initialStock: 1 }))).body.data;
    const v = p.variants[0];
    const checks = [
      api().get(`${base(b.business)}/products/${p.id}`).set(auth(b.owner)),
      api().patch(`${base(b.business)}/products/${p.id}`).set(auth(b.owner)).send({ version: 1, name: 'hijack' }),
      api().patch(`${base(b.business)}/variants/${v.id}`).set(auth(b.owner)).send({ version: 1, sellingPrice: '0.00' }),
      api().get(`${base(b.business)}/variants/${v.id}/movements`).set(auth(b.owner)),
      api().delete(`${base(b.business)}/products/${p.id}`).set(auth(b.owner)),
      postIdem(b.owner, `${base(b.business)}/inventory/adjustments`, { variantId: v.id, quantityDelta: -1, reason: 'LOST' }),
      postIdem(b.owner, `${base(b.business)}/purchases`, { items: [{ variantId: v.id, quantity: 1, unitCost: '1.0000' }] }),
      api().get(`${base(a.business)}/products/${p.id}`).set(auth(b.owner)),
    ];
    for (const res of await Promise.all(checks)) expect(res.status).toBe(404);
    expect((await api().get(`${base(a.business)}/products/${p.id}`).set(auth(a.owner))).body.data.name).toBe('Perfume A');
  });
});
