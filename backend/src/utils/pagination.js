import { badRequest } from './errors.js';

/** Opaque cursor = base64url(JSON). Cursor contents are validated by callers. */
export const encodeCursor = (obj) => Buffer.from(JSON.stringify(obj)).toString('base64url');

export function decodeCursor(cursor) {
  if (!cursor) return null;
  try {
    return JSON.parse(Buffer.from(cursor, 'base64url').toString('utf8'));
  } catch {
    throw badRequest('INVALID_CURSOR', 'The pagination cursor is invalid.');
  }
}

/**
 * Keyset pagination on (createdAt DESC, id DESC).
 * Fetch `limit + 1` rows with `keysetWhere(cursor)` and pass them here.
 */
export function keysetWhere(cursor) {
  const c = decodeCursor(cursor);
  if (!c) return {};
  if (typeof c.createdAt !== 'string' || typeof c.id !== 'string') throw badRequest('INVALID_CURSOR', 'The pagination cursor is invalid.');
  const createdAt = new Date(c.createdAt);
  return { OR: [{ createdAt: { lt: createdAt } }, { createdAt, id: { lt: c.id } }] };
}

export function pageResult(rows, limit) {
  const hasMore = rows.length > limit;
  const items = hasMore ? rows.slice(0, limit) : rows;
  const last = items.at(-1);
  return {
    items,
    nextCursor: hasMore && last ? encodeCursor({ createdAt: last.createdAt.toISOString(), id: last.id }) : null,
  };
}
