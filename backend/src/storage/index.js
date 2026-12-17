// File storage behind a small interface so the driver can change (local disk now; S3-compatible
// object storage such as Supabase Storage at deployment — Phase 10).
import { env } from '../config/env.js';
import { LocalStorage } from './localStorage.js';

/** @typedef {{ put(key: string, data: Buffer): Promise<void>, get(key: string): Promise<Buffer|null>, remove(key: string): Promise<void> }} Storage */

let instance;

/** @returns {Storage} */
export function storage() {
  instance ??= new LocalStorage(env.STORAGE_LOCAL_DIR);
  return instance;
}
