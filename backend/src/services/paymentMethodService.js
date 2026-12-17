import { prisma, withTransaction } from '../db/prisma.js';
import { newId } from '../utils/ids.js';
import { notFound, versionConflict } from '../utils/errors.js';
import { serializePaymentMethod } from '../utils/serializers.js';
import { audit } from './auditService.js';
import { recordChange } from './changeLogService.js';

export async function listPaymentMethods(businessId, { includeInactive }) {
  const rows = await prisma.paymentMethod.findMany({
    where: { businessId, ...(includeInactive ? {} : { isActive: true }) },
    orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
  });
  return rows.map(serializePaymentMethod);
}

export async function createPaymentMethod(tx, ctx, actorUserId, input, meta) {
  const max = await tx.paymentMethod.aggregate({ where: { businessId: ctx.businessId }, _max: { sortOrder: true } });
  const pm = await tx.paymentMethod.create({
    data: {
      id: input.id ?? newId(),
      businessId: ctx.businessId,
      name: input.name,
      type: input.type,
      sortOrder: input.sortOrder ?? (max._max.sortOrder ?? -1) + 1,
    },
  });
  await recordChange(tx, ctx.businessId, 'payment_method', pm.id);
  await audit({ businessId: ctx.businessId, actorUserId, action: 'payment_method.create', entityType: 'payment_method', entityId: pm.id, after: serializePaymentMethod(pm), meta }, tx);
  return serializePaymentMethod(pm);
}

export async function updatePaymentMethod(ctx, actorUserId, id, { version, ...changes }, meta) {
  return withTransaction(async (tx) => {
    const current = await tx.paymentMethod.findFirst({ where: { id, businessId: ctx.businessId } });
    if (!current) throw notFound('Payment method');
    const { count } = await tx.paymentMethod.updateMany({ where: { id, version }, data: { ...changes, version: { increment: 1 } } });
    if (count !== 1) throw versionConflict(current.version);
    const after = await tx.paymentMethod.findUniqueOrThrow({ where: { id } });
    await recordChange(tx, ctx.businessId, 'payment_method', id);
    await audit({ businessId: ctx.businessId, actorUserId, action: 'payment_method.update', entityType: 'payment_method', entityId: id, before: serializePaymentMethod(current), after: serializePaymentMethod(after), meta }, tx);
    return serializePaymentMethod(after);
  });
}
