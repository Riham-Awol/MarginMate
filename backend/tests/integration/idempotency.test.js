import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { api, auth, ownerWithBusiness } from '../helpers/api.js';
import { prisma } from '../helpers/db.js';

const createMethod = (owner, businessId, body, key) =>
  api().post(`/api/v1/businesses/${businessId}/payment-methods`).set(auth(owner)).set('Idempotency-Key', key).send(body);

describe('idempotent writes (payment methods as the first example)', () => {
  it('requires an Idempotency-Key', async () => {
    const { owner, business } = await ownerWithBusiness();
    const res = await api().post(`/api/v1/businesses/${business.id}/payment-methods`).set(auth(owner)).send({ name: 'M-Pesa', type: 'MOBILE_MONEY' });
    expect(res.status).toBe(400);
    expect(res.body.error.details[0]).toMatchObject({ location: 'headers', path: 'idempotency-key' });
  });

  it('replays the original response for a retried request', async () => {
    const { owner, business } = await ownerWithBusiness();
    const key = randomUUID();
    const first = await createMethod(owner, business.id, { name: 'M-Pesa', type: 'MOBILE_MONEY' }, key);
    const retry = await createMethod(owner, business.id, { type: 'MOBILE_MONEY', name: 'M-Pesa' }, key); // same payload, different key order
    expect(first.status).toBe(201);
    expect(retry.status).toBe(200);
    expect(retry.headers['idempotent-replayed']).toBe('true');
    expect(retry.body.data).toEqual(first.body.data);
    expect(await prisma.paymentMethod.count({ where: { businessId: business.id, name: 'M-Pesa' } })).toBe(1);
  });

  it('rejects reuse of a key with a different payload', async () => {
    const { owner, business } = await ownerWithBusiness();
    const key = randomUUID();
    await createMethod(owner, business.id, { name: 'Awash transfer', type: 'BANK_TRANSFER' }, key);
    const res = await createMethod(owner, business.id, { name: 'Dashen transfer', type: 'BANK_TRANSFER' }, key);
    expect(res.status).toBe(409);
    expect(res.body.error.code).toBe('IDEMPOTENCY_KEY_REUSED');
  });

  it('applies concurrent duplicates exactly once', async () => {
    const { owner, business } = await ownerWithBusiness();
    const key = randomUUID();
    const results = await Promise.all(Array.from({ length: 8 }, () => createMethod(owner, business.id, { name: 'Concurrent', type: 'OTHER' }, key)));
    expect(results.every((r) => [200, 201].includes(r.status))).toBe(true);
    expect(results.filter((r) => r.status === 201)).toHaveLength(1);
    expect(new Set(results.map((r) => r.body.data.id)).size).toBe(1);
    expect(await prisma.paymentMethod.count({ where: { businessId: business.id, name: 'Concurrent' } })).toBe(1);
    expect(await prisma.syncOperation.count({ where: { businessId: business.id, opId: key } })).toBe(1);
  });

  it('does not record failed attempts, so the client can retry after fixing the problem', async () => {
    const { owner, business } = await ownerWithBusiness();
    const key = randomUUID();
    const fixedId = randomUUID();
    // Force a failure inside the transaction: reuse an existing id.
    const existing = await prisma.paymentMethod.findFirst({ where: { businessId: business.id } });
    const failed = await createMethod(owner, business.id, { id: existing.id, name: 'Clash', type: 'OTHER' }, key);
    expect(failed.status).toBe(409);
    expect(await prisma.syncOperation.count({ where: { businessId: business.id, opId: key } })).toBe(0);
    const ok = await createMethod(owner, business.id, { id: fixedId, name: 'Clash', type: 'OTHER' }, randomUUID());
    expect(ok.status).toBe(201);
  });

  it('keys are scoped per business', async () => {
    const a = await ownerWithBusiness();
    const b = await ownerWithBusiness();
    const key = randomUUID();
    expect((await createMethod(a.owner, a.business.id, { name: 'Shared key', type: 'OTHER' }, key)).status).toBe(201);
    expect((await createMethod(b.owner, b.business.id, { name: 'Shared key', type: 'OTHER' }, key)).status).toBe(201);
  });
});

describe('payment method updates', () => {
  it('renames, deactivates and hides inactive methods by default', async () => {
    const { owner, business } = await ownerWithBusiness();
    const base = `/api/v1/businesses/${business.id}/payment-methods`;
    const other = (await api().get(base).set(auth(owner))).body.data.find((m) => m.name === 'Other');
    const res = await api().patch(`${base}/${other.id}`).set(auth(owner)).send({ version: 1, isActive: false });
    expect(res.body.data).toMatchObject({ isActive: false, version: 2 });
    expect((await api().get(base).set(auth(owner))).body.data.some((m) => m.id === other.id)).toBe(false);
    expect((await api().get(`${base}?includeInactive=true`).set(auth(owner))).body.data.some((m) => m.id === other.id)).toBe(true);
    expect((await api().patch(`${base}/${other.id}`).set(auth(owner)).send({ version: 1, name: 'Stale' })).status).toBe(409);
  });
});
