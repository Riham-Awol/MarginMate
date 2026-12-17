import { prisma, withTransaction, Prisma } from '../db/prisma.js';
import { newId } from '../utils/ids.js';
import { sha256Hex, stableStringify } from '../utils/crypto.js';
import { conflict } from '../utils/errors.js';

const isUniqueViolation = (err) => err instanceof Prisma.PrismaClientKnownRequestError && err.code === 'P2002';

function replay(existing, payloadHash) {
  if (existing.payloadHash !== payloadHash) {
    throw conflict('IDEMPOTENCY_KEY_REUSED', 'This Idempotency-Key was already used for a different request.');
  }
  return { status: existing.httpStatus ?? 200, body: existing.result, replayed: true };
}

/**
 * Executes `work(tx)` exactly once per (businessId, opId).
 *
 * The idempotency record is inserted in the SAME transaction as the business change:
 *  - a retry after success replays the stored result (never re-executes);
 *  - a concurrent duplicate blocks on the unique index, then replays;
 *  - if the work fails, the record rolls back too, so the client may retry.
 *
 * @param {{ businessId: string, opId: string, opType: string, payload: unknown, userId?: string,
 *           deviceId?: string|null, occurredAt?: Date|null }} op
 * @param {(tx: import('@prisma/client').Prisma.TransactionClient) => Promise<{status: number, body: unknown}>} work
 * @returns {Promise<{status: number, body: unknown, replayed: boolean}>}
 */
export async function runIdempotent(op, work) {
  const payloadHash = sha256Hex(stableStringify({ opType: op.opType, payload: op.payload }));
  const key = { businessId_opId: { businessId: op.businessId, opId: op.opId } };

  const existing = await prisma.syncOperation.findUnique({ where: key });
  if (existing) return replay(existing, payloadHash);

  try {
    return await withTransaction(async (tx) => {
      const id = newId();
      await tx.syncOperation.create({
        data: {
          id,
          businessId: op.businessId,
          opId: op.opId,
          userId: op.userId ?? null,
          deviceId: op.deviceId ?? null,
          opType: op.opType,
          payloadHash,
          status: 'APPLIED',
          occurredAt: op.occurredAt ?? null,
        },
      });
      const { status, body } = await work(tx);
      const stored = JSON.parse(JSON.stringify(body ?? null));
      await tx.syncOperation.update({ where: { id }, data: { httpStatus: status, result: stored } });
      return { status, body: stored, replayed: false };
    });
  } catch (err) {
    if (isUniqueViolation(err)) {
      const winner = await prisma.syncOperation.findUnique({ where: key });
      if (winner) return replay(winner, payloadHash);
    }
    throw err;
  }
}

/** Express helper: reads the Idempotency-Key header and sends the (possibly replayed) result. */
export async function sendIdempotent(req, res, opType, payload, work) {
  const result = await runIdempotent(
    {
      businessId: req.ctx.businessId,
      opId: req.valid.headers['idempotency-key'],
      opType,
      payload,
      userId: req.auth.userId,
      deviceId: req.get('x-device-id') ?? null,
    },
    work,
  );
  if (result.replayed) res.setHeader('Idempotent-Replayed', 'true');
  return res.status(result.replayed && result.status === 201 ? 200 : result.status).json(result.body);
}
