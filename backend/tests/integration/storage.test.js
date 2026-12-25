import { randomUUID } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { DatabaseStorage } from '../../src/storage/databaseStorage.js';

describe('database storage', () => {
  it('stores, replaces, reads and removes a file byte for byte', async () => {
    const storage = new DatabaseStorage();
    const key = `${randomUUID()}/${randomUUID()}.png`;
    expect(await storage.get(key)).toBeNull();

    const bytes = Buffer.from([0x00, 0xff, 0x89, 0x50, 0x0a]);
    await storage.put(key, bytes);
    const read = await storage.get(key);
    expect(Buffer.isBuffer(read)).toBe(true);
    expect(read.equals(bytes)).toBe(true);

    await storage.put(key, Buffer.from('new'));
    expect((await storage.get(key)).toString()).toBe('new');
    await storage.remove(key);
    await storage.remove(key); // removing twice is fine
    expect(await storage.get(key)).toBeNull();
  });
});
