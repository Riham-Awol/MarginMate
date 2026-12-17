import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { api, auth, ownerWithBusiness, registerUser, setPlan, verifyEmailOf } from '../helpers/api.js';
import { prisma } from '../helpers/db.js';

const invite = (owner, businessId, body, key = randomUUID()) =>
  api().post(`/api/v1/businesses/${businessId}/members`).set(auth(owner)).set('Idempotency-Key', key).send(body);

const accept = (session, invitationId) => api().post(`/api/v1/me/invitations/${invitationId}/accept`).set(auth(session));

async function inviteAndAccept(owner, businessId, role = 'STAFF') {
  const staff = await registerUser();
  await verifyEmailOf(staff);
  const res = await invite(owner, businessId, { email: staff.email, role });
  if (res.status !== 201) throw new Error(JSON.stringify(res.body));
  const accepted = await accept(staff, res.body.data.id);
  if (accepted.status !== 200) throw new Error(JSON.stringify(accepted.body));
  return { staff, memberId: accepted.body.data.memberId };
}

describe('staff invitations', () => {
  it('requires the Business plan', async () => {
    const { owner, business } = await ownerWithBusiness();
    const res = await invite(owner, business.id, { email: 'staff@example.test', role: 'STAFF' });
    expect(res.status).toBe(403);
    expect(res.body.error).toMatchObject({ code: 'FEATURE_NOT_IN_PLAN', details: { requiredPlan: 'BUSINESS' } });
  });

  it('invites and accepts; the staff member gets access with STAFF permissions', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const { staff } = await inviteAndAccept(owner, business.id);
    const res = await api().get(`/api/v1/businesses/${business.id}`).set(auth(staff));
    expect(res.status).toBe(200);
    expect(res.body.data.myRole).toBe('STAFF');
    expect(res.body.data.myPermissions).not.toContain('costs.read');
    const list = await api().get(`/api/v1/businesses/${business.id}/members`).set(auth(owner));
    expect(list.body.data.map((m) => m.role)).toEqual(['OWNER', 'STAFF']);
  });

  it('only the invited email can accept', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const sent = await invite(owner, business.id, { email: 'intended@example.test', role: 'STAFF' });
    const intruder = await registerUser();
    await verifyEmailOf(intruder);
    expect((await api().get('/api/v1/me/invitations').set(auth(intruder))).body.data).toEqual([]);
    expect((await accept(intruder, sent.body.data.id)).status).toBe(404);
  });

  it('lists pending invitations for my email; acceptance requires a verified email', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const staff = await registerUser();
    const sent = await invite(owner, business.id, { email: staff.email, role: 'MANAGER' });
    const list = await api().get('/api/v1/me/invitations').set(auth(staff));
    expect(list.body.data).toEqual([expect.objectContaining({ id: sent.body.data.id, businessName: 'Hana Boutique', role: 'MANAGER', invitedByName: 'Test Seller' })]);
    const unverified = await accept(staff, sent.body.data.id);
    expect(unverified.status).toBe(403);
    expect(unverified.body.error.code).toBe('EMAIL_NOT_VERIFIED');
    await verifyEmailOf(staff);
    expect((await accept(staff, sent.body.data.id)).status).toBe(200);
    expect((await api().get('/api/v1/me/invitations').set(auth(staff))).body.data).toEqual([]);
  });

  it('expired invitations cannot be accepted', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const staff = await registerUser();
    await verifyEmailOf(staff);
    const sent = await invite(owner, business.id, { email: staff.email, role: 'STAFF' });
    await prisma.businessMember.updateMany({ where: { businessId: business.id, status: 'INVITED' }, data: { inviteExpiresAt: new Date(Date.now() - 1) } });
    expect((await accept(staff, sent.body.data.id)).status).toBe(404);
  });

  it('rejects duplicate pending invitations and existing members', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    await invite(owner, business.id, { email: 'dup@example.test', role: 'STAFF' });
    expect((await invite(owner, business.id, { email: 'DUP@example.test', role: 'MANAGER' })).body.error.code).toBe('ALREADY_INVITED');
    const { staff } = await inviteAndAccept(owner, business.id);
    expect((await invite(owner, business.id, { email: staff.email, role: 'STAFF' })).body.error.code).toBe('ALREADY_MEMBER');
  });

  it('enforces the staff seat limit (5 on Business), including pending invites', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    for (let i = 0; i < 5; i += 1) expect((await invite(owner, business.id, { email: `seat${i}@example.test`, role: 'STAFF' })).status).toBe(201);
    const sixth = await invite(owner, business.id, { email: 'seat6@example.test', role: 'STAFF' });
    expect(sixth.status).toBe(403);
    expect(sixth.body.error.code).toBe('PLAN_LIMIT_REACHED');
  });

  it('replays a retried invite instead of creating a duplicate', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const key = randomUUID();
    const body = { email: 'retry@example.test', role: 'STAFF' };
    const first = await invite(owner, business.id, body, key);
    const second = await invite(owner, business.id, body, key);
    expect(first.status).toBe(201);
    expect(second.status).toBe(200);
    expect(second.headers['idempotent-replayed']).toBe('true');
    expect(second.body.data.id).toBe(first.body.data.id);
    expect(await prisma.businessMember.count({ where: { businessId: business.id, invitedEmail: 'retry@example.test' } })).toBe(1);
  });
});

describe('roles and permissions', () => {
  it('staff cannot manage the business, staff or audit log', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const { staff } = await inviteAndAccept(owner, business.id);
    const base = `/api/v1/businesses/${business.id}`;
    expect((await api().patch(base).set(auth(staff)).send({ version: 1, name: 'Mine now' })).status).toBe(403);
    expect((await invite(staff, business.id, { email: 'x@example.test', role: 'STAFF' })).status).toBe(403);
    expect((await api().get(`${base}/audit-logs`).set(auth(staff))).status).toBe(403);
    expect((await api().post(`${base}/payment-methods`).set(auth(staff)).set('Idempotency-Key', randomUUID()).send({ name: 'X', type: 'CASH' })).status).toBe(403);
  });

  it('managers can manage settings but not staff', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const { staff: manager } = await inviteAndAccept(owner, business.id, 'MANAGER');
    const base = `/api/v1/businesses/${business.id}`;
    expect((await api().patch(base).set(auth(manager)).send({ version: 1, name: 'Renamed by manager' })).status).toBe(200);
    expect((await invite(manager, business.id, { email: 'y@example.test', role: 'STAFF' })).status).toBe(403);
  });

  it('permission overrides take effect; owner-only permissions cannot be granted', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const { staff, memberId } = await inviteAndAccept(owner, business.id);
    const url = `/api/v1/businesses/${business.id}/members/${memberId}`;
    const bad = await api().patch(url).set(auth(owner)).send({ version: 2, permissions: { grant: ['not.a.permission'] } });
    expect(bad.status).toBe(400);
    const ok = await api().patch(url).set(auth(owner)).send({ version: 2, permissions: { grant: ['audit.read', 'staff.manage'] } });
    expect(ok.status).toBe(200);
    const me = await api().get(`/api/v1/businesses/${business.id}`).set(auth(staff));
    expect(me.body.data.myPermissions).toContain('audit.read');
    expect(me.body.data.myPermissions).not.toContain('staff.manage');
  });

  it("the owner's role cannot be changed and the owner cannot be removed", async () => {
    const { owner, business } = await ownerWithBusiness();
    const ownerMember = await prisma.businessMember.findFirst({ where: { businessId: business.id, role: 'OWNER' } });
    const url = `/api/v1/businesses/${business.id}/members/${ownerMember.id}`;
    expect((await api().patch(url).set(auth(owner)).send({ version: 1, role: 'STAFF' })).status).toBe(403);
    expect((await api().delete(url).set(auth(owner))).status).toBe(403);
  });

  it('removing a member revokes access immediately; they can be re-invited', async () => {
    const { owner, business } = await ownerWithBusiness();
    await setPlan(business.id, 'BUSINESS');
    const { staff, memberId } = await inviteAndAccept(owner, business.id);
    const res = await api().delete(`/api/v1/businesses/${business.id}/members/${memberId}`).set(auth(owner));
    expect(res.body.data.status).toBe('REMOVED');
    expect((await api().get(`/api/v1/businesses/${business.id}`).set(auth(staff))).status).toBe(404);

    const again = await invite(owner, business.id, { email: staff.email, role: 'MANAGER' });
    const back = await accept(staff, again.body.data.id);
    expect(back.status).toBe(200);
    expect(back.body.data).toMatchObject({ role: 'MANAGER', memberId });
  });

  it('audit log records staff changes; filtering by person needs staff-activity', async () => {
    const { owner, business } = await ownerWithBusiness();
    const ownerUser = await prisma.user.findUnique({ where: { email: owner.email } });
    const free = await api().get(`/api/v1/businesses/${business.id}/audit-logs?actorUserId=${ownerUser.id}`).set(auth(owner));
    expect(free.body.error.code).toBe('FEATURE_NOT_IN_PLAN');
    await setPlan(business.id, 'BUSINESS');
    await inviteAndAccept(owner, business.id);
    const logs = await api().get(`/api/v1/businesses/${business.id}/audit-logs?limit=2`).set(auth(owner));
    expect(logs.status).toBe(200);
    expect(logs.body.data).toHaveLength(2);
    expect(logs.body.meta.nextCursor).toBeTruthy();
    const page2 = await api().get(`/api/v1/businesses/${business.id}/audit-logs?limit=2&cursor=${logs.body.meta.nextCursor}`).set(auth(owner));
    const actions = [...logs.body.data, ...page2.body.data].map((l) => l.action);
    expect(actions).toEqual(expect.arrayContaining(['member.join', 'member.invite']));
    expect(new Set([...logs.body.data, ...page2.body.data].map((l) => l.id)).size).toBe(actions.length);
  });
});
