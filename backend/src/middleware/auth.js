import { verifyAccessToken } from '../services/tokenService.js';
import { prisma } from '../db/prisma.js';
import { unauthenticated } from '../utils/errors.js';

/**
 * Requires a valid access token and an active user.
 * Sets `req.auth = { userId, user }`.
 */
export async function requireAuth(req, _res, next) {
  const header = req.get('authorization') ?? '';
  const [scheme, token] = header.split(' ');
  if (scheme?.toLowerCase() !== 'bearer' || !token) throw unauthenticated();
  const claims = verifyAccessToken(token); // throws TOKEN_EXPIRED / UNAUTHENTICATED
  const user = await prisma.user.findUnique({ where: { id: claims.sub } });
  if (!user || user.deletedAt || user.status !== 'ACTIVE') throw unauthenticated();
  req.auth = { userId: user.id, user, deviceId: claims.did ?? null };
  next();
}
