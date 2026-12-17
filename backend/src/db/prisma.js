import { PrismaClient, Prisma } from '@prisma/client';
import { PrismaPg } from '@prisma/adapter-pg';
import { env } from '../config/env.js';

export { Prisma };

export const prisma = new PrismaClient({
  adapter: new PrismaPg({ connectionString: env.DATABASE_URL }),
});

/**
 * Runs `fn` inside an interactive transaction.
 * Use for every multi-step financial, inventory or membership change.
 * @template T
 * @param {(tx: import('@prisma/client').Prisma.TransactionClient) => Promise<T>} fn
 * @returns {Promise<T>}
 */
export function withTransaction(fn, options = {}) {
  return prisma.$transaction(fn, { maxWait: 5000, timeout: 15000, ...options });
}
