import argon2 from 'argon2';
import { prisma, withTransaction, Prisma } from '../db/prisma.js';
import { env } from '../config/env.js';
import { newId } from '../utils/ids.js';
import { randomInt } from 'node:crypto';
import { randomToken } from '../utils/crypto.js';
import { AppError, conflict, unauthenticated, badRequest } from '../utils/errors.js';
import { hashSecret, issueSession, revokeAllForUser } from './tokenService.js';
import { audit } from './auditService.js';
import { sendEmail } from './emailService.js';
import { serializeUser } from '../utils/serializers.js';

const HASH_OPTIONS = { type: argon2.argon2id, memoryCost: env.ARGON2_MEMORY_KIB, timeCost: env.ARGON2_TIME_COST, parallelism: 1 };
const EMAIL_VERIFY_TTL_MS = 24 * 3_600_000;
const PASSWORD_RESET_TTL_MS = 15 * 60_000;

export const hashPassword = (password) => argon2.hash(password, HASH_OPTIONS);

// Verified against when the email is unknown, so response time does not reveal which emails exist.
let dummyHash;
const getDummyHash = async () => (dummyHash ??= await hashPassword(randomToken(16)));

async function verifyPassword(hash, password) {
  try {
    return await argon2.verify(hash, password);
  } catch {
    return false;
  }
}

const CODE_MAX_ATTEMPTS = 5;
const codeHash = (userId, type, code) => hashSecret(`${userId}:${type}:${code}`);

/**
 * Creates a 6-digit one-time code (email verification / password reset).
 * Codes are typed into the app, so they work without app links or a website.
 * Only the newest code of a type stays valid; it is stored only as a keyed hash.
 */
async function createOneTimeCode(tx, userId, type, ttlMs) {
  await tx.authToken.updateMany({ where: { userId, type, usedAt: null }, data: { usedAt: new Date() } });
  const code = String(randomInt(0, 1_000_000)).padStart(6, '0');
  await tx.authToken.create({
    data: { id: newId(), userId, type, tokenHash: codeHash(userId, type, code), expiresAt: new Date(Date.now() + ttlMs) },
  });
  return code;
}

const invalidCode = (details) => badRequest('INVALID_CODE', 'The code is incorrect or has expired. Request a new code.', details);

/**
 * Checks a code for a user. Wrong guesses are counted; after CODE_MAX_ATTEMPTS the code is dead,
 * so a 6-digit code cannot be brute-forced. Wrong attempts are committed even though we throw.
 */
async function consumeOneTimeCode(userId, type, code) {
  const record = await prisma.authToken.findFirst({
    where: { userId, type, usedAt: null, expiresAt: { gt: new Date() } },
    orderBy: { createdAt: 'desc' },
  });
  if (!record || record.attempts >= CODE_MAX_ATTEMPTS) throw invalidCode({ attemptsRemaining: 0 });
  if (record.tokenHash !== codeHash(userId, type, code)) {
    const updated = await prisma.authToken.update({ where: { id: record.id }, data: { attempts: { increment: 1 } } });
    throw invalidCode({ attemptsRemaining: Math.max(0, CODE_MAX_ATTEMPTS - updated.attempts) });
  }
  return record;
}

/** Marks a checked code as used inside the caller's transaction (fails if used concurrently). */
async function markCodeUsed(tx, record) {
  const { count } = await tx.authToken.updateMany({ where: { id: record.id, usedAt: null }, data: { usedAt: new Date() } });
  if (count !== 1) throw invalidCode({ attemptsRemaining: 0 });
}

async function listBusinesses(userId) {
  const memberships = await prisma.businessMember.findMany({
    where: { userId, status: 'ACTIVE', business: { deletedAt: null } },
    include: { business: { select: { id: true, name: true, baseCurrency: true } } },
    orderBy: { createdAt: 'asc' },
  });
  return memberships.map((m) => ({ id: m.business.id, name: m.business.name, baseCurrency: m.business.baseCurrency, role: m.role }));
}

export async function register({ fullName, email, password, phone, preferredLocale, deviceId }, meta) {
  const passwordHash = await hashPassword(password);
  let verifyCode;
  let result;
  try {
    result = await withTransaction(async (tx) => {
      const user = await tx.user.create({
        data: { id: newId(), email, passwordHash, fullName, phone: phone ?? null, preferredLocale },
      });
      verifyCode = await createOneTimeCode(tx, user.id, 'EMAIL_VERIFY', EMAIL_VERIFY_TTL_MS);
      const session = await issueSession(tx, user, deviceId, meta);
      await audit({ actorUserId: user.id, action: 'auth.register', entityType: 'user', entityId: user.id, meta }, tx);
      return { user, session };
    });
  } catch (err) {
    if (err instanceof Prisma.PrismaClientKnownRequestError && err.code === 'P2002') {
      throw conflict('EMAIL_IN_USE', 'An account with this email already exists. Try signing in.');
    }
    throw err;
  }
  await sendEmail({
    to: result.user.email,
    template: 'verifyEmail',
    locale: result.user.preferredLocale,
    params: { name: result.user.fullName, code: verifyCode },
  });
  return { user: serializeUser(result.user), businesses: [], ...result.session };
}

export async function login({ email, password, deviceId }, meta) {
  const user = await prisma.user.findUnique({ where: { email } });
  const ok = await verifyPassword(user?.passwordHash ?? (await getDummyHash()), password);
  if (!user || !ok || user.deletedAt) {
    if (user) await audit({ actorUserId: user.id, action: 'auth.login_failed', entityType: 'user', entityId: user.id, meta });
    throw unauthenticated('INVALID_CREDENTIALS', 'Email or password is incorrect.');
  }
  if (user.status === 'DISABLED') throw new AppError(403, 'ACCOUNT_DISABLED', 'This account is disabled. Contact support.');

  const session = await withTransaction(async (tx) => {
    let current = user;
    if (user.status === 'PENDING_DELETION') {
      // Signing in during the grace period cancels the deletion request.
      current = await tx.user.update({ where: { id: user.id }, data: { status: 'ACTIVE', deletionRequestedAt: null } });
      await audit({ actorUserId: user.id, action: 'account.deletion_cancelled', entityType: 'user', entityId: user.id, meta }, tx);
    }
    const s = await issueSession(tx, current, deviceId, meta);
    await audit({ actorUserId: user.id, action: 'auth.login', entityType: 'user', entityId: user.id, meta }, tx);
    return { user: current, s };
  });
  return { user: serializeUser(session.user), businesses: await listBusinesses(user.id), ...session.s };
}

/**
 * Rotates a refresh token. Presenting an already-rotated token means it was copied:
 * the whole token family (every descendant session) is revoked.
 */
export async function refresh({ refreshToken, deviceId }, meta) {
  const record = await prisma.refreshToken.findUnique({ where: { tokenHash: hashSecret(refreshToken) }, include: { user: true } });
  if (!record) throw unauthenticated();

  if (record.revokedAt) {
    if (record.revokedReason === 'ROTATED') {
      await prisma.refreshToken.updateMany({
        where: { familyId: record.familyId, revokedAt: null },
        data: { revokedAt: new Date(), revokedReason: 'REUSE_DETECTED' },
      });
      await audit({ actorUserId: record.userId, action: 'auth.refresh_reuse_detected', entityType: 'user', entityId: record.userId, meta });
    }
    throw unauthenticated();
  }
  if (record.expiresAt <= new Date() || record.deviceId !== deviceId) throw unauthenticated();
  const user = record.user;
  if (user.deletedAt || user.status !== 'ACTIVE') throw unauthenticated();

  return withTransaction(async (tx) => {
    const session = await issueSession(tx, user, deviceId, meta, record.familyId);
    const newRecord = await tx.refreshToken.findUniqueOrThrow({ where: { tokenHash: hashSecret(session.refreshToken) } });
    // Conditional update: if a concurrent request already rotated this token, abort this one.
    const { count } = await tx.refreshToken.updateMany({
      where: { id: record.id, revokedAt: null },
      data: { revokedAt: new Date(), revokedReason: 'ROTATED', replacedById: newRecord.id },
    });
    if (count !== 1) throw unauthenticated();
    return session;
  });
}

export async function logout(userId, refreshToken, meta) {
  await prisma.refreshToken.updateMany({
    where: { userId, tokenHash: hashSecret(refreshToken), revokedAt: null },
    data: { revokedAt: new Date(), revokedReason: 'LOGOUT' },
  });
  await audit({ actorUserId: userId, action: 'auth.logout', entityType: 'user', entityId: userId, meta });
}

export async function logoutAll(userId, meta) {
  await revokeAllForUser(prisma, userId, 'LOGOUT_ALL');
  await audit({ actorUserId: userId, action: 'auth.logout_all', entityType: 'user', entityId: userId, meta });
}

export async function verifyEmail(user, code, meta) {
  if (user.emailVerifiedAt) throw conflict('ALREADY_VERIFIED', 'Your email is already verified.');
  const record = await consumeOneTimeCode(user.id, 'EMAIL_VERIFY', code);
  await withTransaction(async (tx) => {
    await markCodeUsed(tx, record);
    await tx.user.update({ where: { id: user.id }, data: { emailVerifiedAt: new Date() } });
    await audit({ actorUserId: user.id, action: 'auth.email_verified', entityType: 'user', entityId: user.id, meta }, tx);
  });
}

export async function resendVerification(user) {
  if (user.emailVerifiedAt) throw conflict('ALREADY_VERIFIED', 'Your email is already verified.');
  const code = await withTransaction((tx) => createOneTimeCode(tx, user.id, 'EMAIL_VERIFY', EMAIL_VERIFY_TTL_MS));
  await sendEmail({ to: user.email, template: 'verifyEmail', locale: user.preferredLocale, params: { name: user.fullName, code } });
}

/** Always succeeds from the caller's point of view (no account enumeration). */
export async function forgotPassword(email, meta) {
  const user = await prisma.user.findUnique({ where: { email } });
  if (!user || user.deletedAt || user.status === 'DISABLED') return;
  const code = await withTransaction(async (tx) => {
    const c = await createOneTimeCode(tx, user.id, 'PASSWORD_RESET', PASSWORD_RESET_TTL_MS);
    await audit({ actorUserId: user.id, action: 'auth.password_reset_requested', entityType: 'user', entityId: user.id, meta }, tx);
    return c;
  });
  await sendEmail({ to: user.email, template: 'passwordReset', locale: user.preferredLocale, params: { name: user.fullName, code } });
}

export async function resetPassword({ email, code, newPassword }, meta) {
  const user = await prisma.user.findUnique({ where: { email } });
  // Unknown accounts get the same error as a wrong code (no account enumeration).
  if (!user || user.deletedAt || user.status === 'DISABLED') throw invalidCode({ attemptsRemaining: 0 });
  const record = await consumeOneTimeCode(user.id, 'PASSWORD_RESET', code);
  const passwordHash = await hashPassword(newPassword);
  await withTransaction(async (tx) => {
    await markCodeUsed(tx, record);
    // Proving control of the inbox also verifies the email address.
    await tx.user.update({ where: { id: user.id }, data: { passwordHash, emailVerifiedAt: user.emailVerifiedAt ?? new Date() } });
    await revokeAllForUser(tx, user.id, 'PASSWORD_RESET');
    await audit({ actorUserId: user.id, action: 'auth.password_reset', entityType: 'user', entityId: user.id, meta }, tx);
  });
}

export async function changePassword(user, { currentPassword, newPassword, deviceId }, meta) {
  if (!(await verifyPassword(user.passwordHash, currentPassword))) {
    throw new AppError(400, 'INVALID_PASSWORD', 'Your current password is incorrect.');
  }
  const passwordHash = await hashPassword(newPassword);
  return withTransaction(async (tx) => {
    await tx.user.update({ where: { id: user.id }, data: { passwordHash } });
    await revokeAllForUser(tx, user.id, 'PASSWORD_CHANGED');
    await audit({ actorUserId: user.id, action: 'auth.password_changed', entityType: 'user', entityId: user.id, meta }, tx);
    // Keep this device signed in with a fresh session; every other device is signed out.
    return issueSession(tx, user, deviceId, meta);
  });
}

export async function requestAccountDeletion(user, password, meta) {
  if (!(await verifyPassword(user.passwordHash, password))) {
    throw new AppError(400, 'INVALID_PASSWORD', 'Your password is incorrect.');
  }
  const updated = await withTransaction(async (tx) => {
    const u = await tx.user.update({
      where: { id: user.id },
      data: { status: 'PENDING_DELETION', deletionRequestedAt: new Date() },
    });
    await revokeAllForUser(tx, user.id, 'ACCOUNT_DELETION');
    await audit({ actorUserId: user.id, action: 'account.deletion_requested', entityType: 'user', entityId: user.id, meta }, tx);
    return u;
  });
  return serializeUser(updated);
}

export { listBusinesses };
