import { prisma } from '../db/prisma.js';
import { newId } from '../utils/ids.js';

/**
 * Appends an audit log entry. Pass `tx` to make it part of the business change.
 * Never include secrets in `before`/`after`.
 */
export async function audit(
  { businessId = null, actorUserId = null, action, entityType = null, entityId = null, before = null, after = null, meta = {} },
  tx = prisma,
) {
  await tx.auditLog.create({
    data: {
      id: newId(),
      businessId,
      actorUserId,
      action,
      entityType,
      entityId,
      before: before ?? undefined,
      after: after ?? undefined,
      ip: meta.ip ?? null,
      userAgent: meta.userAgent ?? null,
      requestId: meta.requestId ?? null,
    },
  });
}
