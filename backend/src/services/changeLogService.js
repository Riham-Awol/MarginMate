/**
 * Records that an entity changed, feeding the pull side of offline sync (docs/ARCHITECTURE.md §6).
 * Must be called inside the same transaction as the change.
 */
export async function recordChange(tx, businessId, entityType, entityId, operation = 'UPSERT') {
  await tx.changeLog.create({ data: { businessId, entityType, entityId, operation } });
}
