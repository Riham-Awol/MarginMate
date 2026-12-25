import { prisma } from '../db/prisma.js';

/** Stores files in PostgreSQL, for hosts whose disk is not permanent. Suits small, compressed photos. */
export class DatabaseStorage {
  async put(key, data) {
    await prisma.storedFile.upsert({ where: { storageKey: key }, create: { storageKey: key, data }, update: { data } });
  }

  async get(key) {
    const row = await prisma.storedFile.findUnique({ where: { storageKey: key }, select: { data: true } });
    return row ? Buffer.from(row.data) : null;
  }

  async remove(key) {
    await prisma.storedFile.deleteMany({ where: { storageKey: key } });
  }
}
