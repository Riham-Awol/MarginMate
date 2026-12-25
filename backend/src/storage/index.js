// File storage behind a small interface so the driver can change: local disk, or the database for
// hosts without a permanent disk (S3-compatible object storage can be added in Phase 10).
import { env } from '../config/env.js';
import { DatabaseStorage } from './databaseStorage.js';
import { LocalStorage } from './localStorage.js';

/** @typedef {{ put(key: string, data: Buffer): Promise<void>, get(key: string): Promise<Buffer|null>, remove(key: string): Promise<void> }} Storage */

let instance;

/** @returns {Storage} */
export function storage() {
  instance ??= env.STORAGE_DRIVER === 'database' ? new DatabaseStorage() : new LocalStorage(env.STORAGE_LOCAL_DIR);
  return instance;
}
