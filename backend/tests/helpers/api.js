import request from 'supertest';
import { randomUUID } from 'node:crypto';
import { createApp } from '../../src/app.js';
import { memoryOutbox } from '../../src/services/emailService.js';
import { prisma } from '../../src/db/prisma.js';

export const app = createApp();
export const api = () => request(app);

let counter = 0;
export const uniqueEmail = (prefix = 'user') => `${prefix}.${Date.now()}.${(counter += 1)}@example.test`;
export const deviceId = () => `test-device-${randomUUID()}`;

/** Registers a user; returns { user, accessToken, refreshToken, deviceId, email, password }. */
export async function registerUser(overrides = {}) {
  const body = {
    fullName: 'Test Seller',
    email: uniqueEmail(),
    password: 'a-strong-password-1',
    deviceId: deviceId(),
    ...overrides,
  };
  const res = await api().post('/api/v1/auth/register').send(body);
  if (res.status !== 201) throw new Error(`register failed: ${res.status} ${JSON.stringify(res.body)}`);
  return { ...res.body.data, deviceId: body.deviceId, email: body.email, password: body.password };
}

export const auth = (session) => ({ Authorization: `Bearer ${session.accessToken}` });

/** Registers a user and creates their business. */
export async function ownerWithBusiness(businessOverrides = {}) {
  const owner = await registerUser();
  const res = await api()
    .post('/api/v1/businesses')
    .set(auth(owner))
    .send({ name: 'Hana Boutique', businessType: 'CLOTHING', countryCode: 'ET', ...businessOverrides });
  if (res.status !== 201) throw new Error(`create business failed: ${res.status} ${JSON.stringify(res.body)}`);
  return { owner, business: res.body.data };
}

/** Puts a business on a plan directly in the database (stands in for checkout until Phase 8). */
export async function setPlan(businessId, planCode) {
  const plan = await prisma.subscriptionPlan.findUniqueOrThrow({ where: { code: planCode } });
  await prisma.subscription.updateMany({ where: { businessId, status: { in: ['TRIALING', 'ACTIVE', 'GRACE', 'PAST_DUE'] } }, data: { status: 'CANCELED', canceledAt: new Date() } });
  await prisma.subscription.create({
    data: { id: randomUUID(), businessId, planId: plan.id, status: 'ACTIVE', currentPeriodStart: new Date(), currentPeriodEnd: new Date(Date.now() + 30 * 86_400_000) },
  });
}

/** Latest email captured by the memory transport for an address. */
export const lastEmailTo = (to, template) => [...memoryOutbox].reverse().find((m) => m.to === to && (!template || m.template === template));

/** The 6-digit code in a captured email. */
export const codeFrom = (mail) => mail.params.code;

/** Verifies a registered user's email with the code that was emailed to them. */
export async function verifyEmailOf(session) {
  const res = await api().post('/api/v1/auth/verify-email').set(auth(session)).send({ code: codeFrom(lastEmailTo(session.email, 'verifyEmail')) });
  if (res.status !== 204) throw new Error(`verify failed: ${res.status} ${JSON.stringify(res.body)}`);
}

/** Adds an ACTIVE member with a role directly (invitations are tested in members.test.js). */
export async function addMember(businessId, role) {
  const user = await registerUser();
  await prisma.businessMember.create({ data: { id: randomUUID(), businessId, userId: user.user.id, role, status: 'ACTIVE', joinedAt: new Date() } });
  return user;
}

/** POST with a fresh Idempotency-Key. */
export const postIdem = (session, path, body, key = randomUUID()) => api().post(path).set(auth(session)).set('Idempotency-Key', key).send(body);
