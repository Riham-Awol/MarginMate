import { randomUUID } from 'node:crypto';

const SAFE = /^[A-Za-z0-9._-]{1,64}$/;

/** Accepts a client X-Request-Id if it is safe, otherwise generates one; echoes it back. */
export function requestId(req, res, next) {
  const incoming = req.get('x-request-id');
  req.id = incoming && SAFE.test(incoming) ? incoming : randomUUID();
  res.setHeader('X-Request-Id', req.id);
  next();
}

/** Request metadata stored with audit logs and sessions. */
export const requestMeta = (req) => ({
  ip: req.ip ?? null,
  userAgent: req.get('user-agent')?.slice(0, 255) ?? null,
  requestId: req.id ?? null,
});
