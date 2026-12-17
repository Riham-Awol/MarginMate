import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { api, auth, ownerWithBusiness, registerUser } from '../helpers/api.js';
import { prisma } from '../helpers/db.js';

const create = (session, body) => api().post('/api/v1/businesses').set(auth(session)).send(body);

describe('business creation (onboarding)', () => {
  it('defaults Ethiopia to ETB and seeds location, payment methods and a Free plan', async () => {
    const u = await registerUser();
    const res = await create(u, { name: 'Hana Boutique', businessType: 'CLOTHING', countryCode: 'et' });
    expect(res.status).toBe(201);
    const b = res.body.data;
    expect(b).toMatchObject({ baseCurrency: 'ETB', countryCode: 'ET', timezone: 'Africa/Addis_Ababa', version: 1 });
    expect(b.settings).toMatchObject({ allowBackorder: false, weekStartsOn: 1 });

    const methods = await api().get(`/api/v1/businesses/${b.id}/payment-methods`).set(auth(u));
    expect(methods.body.data.map((m) => m.name)).toEqual(['Cash', 'Bank transfer', 'telebirr', 'CBE Birr', 'Other']);
    expect(await prisma.inventoryLocation.count({ where: { businessId: b.id, isDefault: true } })).toBe(1);

    const ent = await api().get(`/api/v1/businesses/${b.id}/entitlements`).set(auth(u));
    expect(ent.body.data).toMatchObject({ planCode: 'FREE', maxActiveProducts: 30, historyDays: 30, usage: { activeProducts: 0, staff: 0, locations: 1 } });
    expect(ent.body.data.features.staff).toBe(false);

    const me = await api().get('/api/v1/me').set(auth(u));
    expect(me.body.data.businesses).toEqual([{ id: b.id, name: 'Hana Boutique', baseCurrency: 'ETB', role: 'OWNER' }]);
    expect(await prisma.changeLog.count({ where: { businessId: b.id } })).toBeGreaterThan(0);
    expect(await prisma.auditLog.count({ where: { businessId: b.id, action: 'business.create' } })).toBe(1);
  });

  it('requires a currency for countries without a default', async () => {
    const u = await registerUser();
    const res = await create(u, { name: 'Shop', businessType: 'OTHER', countryCode: 'ZZ' });
    expect(res.body.error.code).toBe('CURRENCY_REQUIRED');
    const ok = await create(u, { name: 'Shop', businessType: 'OTHER', countryCode: 'ZZ', baseCurrency: 'USD' });
    expect(ok.status).toBe(201);
    expect(ok.body.data.timezone).toBe('UTC');
  });

  it('is idempotent with a client-supplied id', async () => {
    const u = await registerUser();
    const id = randomUUID();
    const body = { id, name: 'Retry Shop', businessType: 'PERFUME', countryCode: 'ET' };
    const [a, b] = [await create(u, body), await create(u, body)];
    expect(a.status).toBe(201);
    expect(b.status).toBe(200);
    expect(b.body.data.id).toBe(id);
    expect(await prisma.business.count({ where: { id } })).toBe(1);
  });

  it('limits one owned business per account (configurable)', async () => {
    const { owner } = await ownerWithBusiness();
    const res = await create(owner, { name: 'Second', businessType: 'OTHER', countryCode: 'ET' });
    expect(res.status).toBe(403);
    expect(res.body.error.code).toBe('PLAN_LIMIT_REACHED');
  });

  it('cannot be raced past the ownership limit', async () => {
    const u = await registerUser();
    const results = await Promise.all([1, 2, 3].map((i) => create(u, { name: `Race ${i}`, businessType: 'OTHER', countryCode: 'ET' })));
    expect(results.filter((r) => r.status === 201)).toHaveLength(1);
  });
});

describe('business profile', () => {
  it('returns my role and permissions', async () => {
    const { owner, business } = await ownerWithBusiness();
    const res = await api().get(`/api/v1/businesses/${business.id}`).set(auth(owner));
    expect(res.body.data.myRole).toBe('OWNER');
    expect(res.body.data.myPermissions).toContain('billing.manage');
  });

  it('updates with optimistic concurrency', async () => {
    const { owner, business } = await ownerWithBusiness();
    const url = `/api/v1/businesses/${business.id}`;
    const ok = await api().patch(url).set(auth(owner)).send({ version: 1, name: 'Hana Boutique PLC', settings: { allowBackorder: true } });
    expect(ok.status).toBe(200);
    expect(ok.body.data).toMatchObject({ name: 'Hana Boutique PLC', version: 2 });
    expect(ok.body.data.settings).toMatchObject({ allowBackorder: true, weekStartsOn: 1 });

    const stale = await api().patch(url).set(auth(owner)).send({ version: 1, name: 'Stale edit' });
    expect(stale.status).toBe(409);
    expect(stale.body.error).toMatchObject({ code: 'VERSION_CONFLICT', details: { currentVersion: 2 } });
  });

  it('audits currency changes separately (history is never converted)', async () => {
    const { owner, business } = await ownerWithBusiness();
    await api().patch(`/api/v1/businesses/${business.id}`).set(auth(owner)).send({ version: 1, baseCurrency: 'USD' });
    expect(await prisma.auditLog.count({ where: { businessId: business.id, action: 'business.currency_change' } })).toBe(1);
  });

  it('rejects invalid settings and timezones', async () => {
    const { owner, business } = await ownerWithBusiness();
    const res = await api().patch(`/api/v1/businesses/${business.id}`).set(auth(owner)).send({ version: 1, timezone: 'Mars/Base', settings: { allowBackorder: 'yes', hacked: true } });
    expect(res.status).toBe(400);
  });
});

describe('business data isolation (IDOR protection)', () => {
  it("a user cannot read or modify another business, and gets 404 rather than 403", async () => {
    const a = await ownerWithBusiness();
    const b = await ownerWithBusiness();
    const target = `/api/v1/businesses/${b.business.id}`;
    for (const req of [
      api().get(target),
      api().patch(target).send({ version: 1, name: 'Hijacked' }),
      api().get(`${target}/members`),
      api().get(`${target}/payment-methods`),
      api().post(`${target}/payment-methods`).set('Idempotency-Key', randomUUID()).send({ name: 'X', type: 'CASH' }),
      api().get(`${target}/entitlements`),
      api().get(`${target}/audit-logs`),
    ]) {
      const res = await req.set(auth(a.owner));
      expect(res.status).toBe(404);
      expect(res.body.error.code).toBe('NOT_FOUND');
    }
    const untouched = await prisma.business.findUnique({ where: { id: b.business.id } });
    expect(untouched.name).toBe('Hana Boutique');
  });

  it('cannot reach another business’s records through its own business path', async () => {
    const a = await ownerWithBusiness();
    const b = await ownerWithBusiness();
    const foreignMethod = await prisma.paymentMethod.findFirst({ where: { businessId: b.business.id } });
    const res = await api()
      .patch(`/api/v1/businesses/${a.business.id}/payment-methods/${foreignMethod.id}`)
      .set(auth(a.owner))
      .send({ version: 1, name: 'Stolen' });
    expect(res.status).toBe(404);
    expect((await prisma.paymentMethod.findUnique({ where: { id: foreignMethod.id } })).name).toBe(foreignMethod.name);
  });

  it('treats malformed ids as not found', async () => {
    const a = await ownerWithBusiness();
    expect((await api().get('/api/v1/businesses/not-a-uuid').set(auth(a.owner))).status).toBe(404);
  });
});
