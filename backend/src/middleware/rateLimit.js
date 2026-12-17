import { rateLimit, ipKeyGenerator } from 'express-rate-limit';
import { env } from '../config/env.js';
import { AppError } from '../utils/errors.js';

const handler = (_req, _res, next, options) => {
  const err = new AppError(429, 'RATE_LIMITED', 'Too many requests. Please wait and try again.');
  err.headers = { 'Retry-After': String(Math.ceil(options.windowMs / 1000)) };
  next(err);
};

const make = (opts) =>
  rateLimit({
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    skip: () => !env.RATE_LIMIT_ENABLED,
    handler,
    ...opts,
  });

const ip = (req) => ipKeyGenerator(req.ip ?? '');
const emailOf = (req) => String(req.body?.email ?? '').trim().toLowerCase();

/** Per IP + email: slows credential stuffing against one account. */
export const loginLimiter = make({
  windowMs: 60_000,
  limit: env.RATE_LIMIT_LOGIN_PER_MINUTE,
  keyGenerator: (req) => `${ip(req)}|${emailOf(req)}`,
});

/** Per IP across all emails: slows spraying many accounts. */
export const loginIpLimiter = make({ windowMs: 3_600_000, limit: env.RATE_LIMIT_LOGIN_PER_HOUR_IP, keyGenerator: ip });

/** Per email per hour: caps how many one-time codes can be requested (and so guessed) per account. */
export const codeEmailLimiter = make({ windowMs: 3_600_000, limit: env.RATE_LIMIT_CODES_PER_HOUR, keyGenerator: (req) => `code|${emailOf(req)}` });

export const registerLimiter = make({ windowMs: 3_600_000, limit: env.RATE_LIMIT_REGISTER_PER_HOUR, keyGenerator: ip });

/** General authenticated API limit, keyed by user when known. */
export const apiLimiter = make({
  windowMs: 60_000,
  limit: env.RATE_LIMIT_API_PER_MINUTE,
  keyGenerator: (req) => req.auth?.userId ?? ip(req),
});
