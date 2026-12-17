// Runs in every test file: start from a clean, seeded test database.
import { afterAll, beforeAll } from 'vitest';
import { prisma, resetDatabase } from './db.js';

beforeAll(async () => {
  await resetDatabase();
});

afterAll(async () => {
  await prisma.$disconnect();
});
