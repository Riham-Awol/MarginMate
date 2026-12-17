import jwt from 'jsonwebtoken';
import { env } from '../config/env.js';
import { hmacHex, randomToken } from '../utils/crypto.js';
import { newId } from '../utils/ids.js';
import { unauthenticated } from '../utils/errors.js';

const ALG = 'HS256';

/** Short-lived JWT access token. Kept in memory on the device, never persisted. */
export function issueAccessToken(user, deviceId) {
  return jwt.sign({ typ: 'access', did: deviceId ?? undefined }, env.JWT_ACCESS_SECRET, {
    algorithm: ALG,
    subject: user.id,
    expiresIn: env.JWT_ACCESS_TTL_SECONDS,
    issuer: env.JWT_ISSUER,
    audience: env.JWT_AUDIENCE,
    jwtid: newId(),
  });
}

export function verifyAccessToken(token) {
  try {
    const claims = jwt.verify(token, env.JWT_ACCESS_SECRET, {
      algorithms: [ALG],
      issuer: env.JWT_ISSUER,
      audience: env.JWT_AUDIENCE,
    });
    if (claims.typ !== 'access' || typeof claims.sub !== 'string') throw unauthenticated();
    return claims;
  } catch (err) {
    if (err?.name === 'TokenExpiredError') throw unauthenticated('TOKEN_EXPIRED', 'Your session expired.');
    throw unauthenticated();
  }
}

/** Refresh tokens and one-time tokens are stored only as keyed hashes. */
export const hashSecret = (token) => hmacHex(env.REFRESH_TOKEN_PEPPER, token);

/**
 * Creates and stores a new opaque refresh token.
 * @returns {Promise<{ token: string, record: object }>}
 */
export async function createRefreshToken(tx, { userId, deviceId, familyId, meta }) {
  const token = randomToken(32);
  const record = await tx.refreshToken.create({
    data: {
      id: newId(),
      userId,
      deviceId,
      familyId: familyId ?? newId(),
      tokenHash: hashSecret(token),
      expiresAt: new Date(Date.now() + env.REFRESH_TOKEN_TTL_DAYS * 86_400_000),
      ip: meta?.ip ?? null,
      userAgent: meta?.userAgent ?? null,
    },
  });
  return { token, record };
}

/** Issues an access + refresh pair for a device. */
export async function issueSession(tx, user, deviceId, meta, familyId) {
  const { token: refreshToken, record } = await createRefreshToken(tx, { userId: user.id, deviceId, familyId, meta });
  return {
    accessToken: issueAccessToken(user, deviceId),
    accessTokenExpiresIn: env.JWT_ACCESS_TTL_SECONDS,
    refreshToken,
    refreshTokenExpiresAt: record.expiresAt.toISOString(),
    tokenType: 'Bearer',
  };
}

export async function revokeAllForUser(tx, userId, reason) {
  await tx.refreshToken.updateMany({
    where: { userId, revokedAt: null },
    data: { revokedAt: new Date(), revokedReason: reason },
  });
}
