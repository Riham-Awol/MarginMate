import { Prisma } from '@prisma/client';
import { AppError } from '../utils/errors.js';
import { logger } from '../config/logger.js';

/** Converts known library errors into AppErrors; everything else becomes a safe 500. */
function normalize(err) {
  if (err instanceof AppError) return err;
  if (err?.type === 'entity.parse.failed') return new AppError(400, 'INVALID_JSON', 'The request body is not valid JSON.');
  if (err?.type === 'entity.too.large') return new AppError(413, 'PAYLOAD_TOO_LARGE', 'The request body is too large.');
  if (err instanceof Prisma.PrismaClientKnownRequestError) {
    if (err.code === 'P2002') return new AppError(409, 'DUPLICATE', 'A record with these details already exists.');
    if (err.code === 'P2025') return new AppError(404, 'NOT_FOUND', 'Resource not found.');
    if (err.code === 'P2003') return new AppError(422, 'BUSINESS_RULE_VIOLATION', 'A referenced record does not exist.');
    // Deadlock / serialization failure: nothing was saved; the same request can safely be retried.
    const pg = err.meta?.driverAdapterError?.cause?.originalCode;
    if (pg === '40P01' || pg === '40001') {
      const e = new AppError(503, 'TRY_AGAIN', 'The server was busy with a conflicting change. Please try again.');
      e.headers = { 'Retry-After': '1' };
      return e;
    }
  }
  return null;
}

export function notFoundHandler(req, _res, next) {
  next(new AppError(404, 'ROUTE_NOT_FOUND', `No route for ${req.method} ${req.path}.`));
}

// Express recognises error handlers by their 4-argument signature.
export function errorHandler(err, req, res, _next) {
  const appError = normalize(err);
  if (!appError) {
    (req.log ?? logger).error({ err, requestId: req.id }, 'Unhandled error');
    return res.status(500).json({
      error: { code: 'INTERNAL_ERROR', message: 'Something went wrong. Please try again.', requestId: req.id },
    });
  }
  if (appError.status >= 500) (req.log ?? logger).error({ err }, appError.message);
  if (appError.headers) res.set(appError.headers);
  return res.status(appError.status).json({
    error: { code: appError.code, message: appError.message, details: appError.details, requestId: req.id },
  });
}
