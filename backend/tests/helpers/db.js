import { prisma } from '../../src/db/prisma.js';
import { seedReferenceData } from '../../prisma/seed.js';

/** Empties every table, then re-seeds reference data (plans, system categories). */
export async function resetDatabase() {
  const rows = await prisma.$queryRaw`
    SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename <> '_prisma_migrations'`;
  const tables = rows.map((r) => `"public"."${r.tablename}"`).join(', ');
  await prisma.$executeRawUnsafe(`TRUNCATE TABLE ${tables} RESTART IDENTITY CASCADE`);
  await seedReferenceData(prisma);
}

export { prisma };
