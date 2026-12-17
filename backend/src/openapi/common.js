// Shared schemas used by validators and API documentation.
import { z } from './registry.js';
import { MONEY_PATTERN } from '../utils/money.js';

export const uuid = z.string().uuid();
export const money = z.string().regex(MONEY_PATTERN, 'Use a decimal string with up to 2 decimals, e.g. "1250.00"');

export const ErrorResponse = z
  .object({
    error: z.object({
      code: z.string().openapi({ example: 'VALIDATION_ERROR' }),
      message: z.string(),
      details: z.any().optional(),
      requestId: z.string().optional(),
    }),
  })
  .openapi('ErrorResponse');

export const Meta = z.object({ requestId: z.string(), nextCursor: z.string().nullable().optional() });

/** Wraps a data schema in the standard `{ data, meta }` envelope. */
export const envelope = (data) => z.object({ data, meta: Meta });

export const paginationQuery = z.object({
  limit: z.coerce.number().int().min(1).max(100).default(50),
  cursor: z.string().max(500).optional(),
});

export const idempotencyHeader = z.object({
  'idempotency-key': uuid.openapi({ description: 'Client-generated UUID; retries with the same key are never applied twice.' }),
});
