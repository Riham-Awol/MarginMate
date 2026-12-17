// Uploaded files (product images now; receipts and logos later).
import { createHash } from 'node:crypto';
import { prisma } from '../db/prisma.js';
import { newId } from '../utils/ids.js';
import { AppError, badRequest, notFound } from '../utils/errors.js';
import { storage } from '../storage/index.js';
import { env } from '../config/env.js';

/** Real type from the first bytes — the declared Content-Type is not trusted. */
export function sniffImage(buf) {
  if (buf.length >= 3 && buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) return { mime: 'image/jpeg', ext: 'jpg' };
  if (buf.length >= 8 && buf.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return { mime: 'image/png', ext: 'png' };
  if (buf.length >= 12 && buf.subarray(0, 4).toString('latin1') === 'RIFF' && buf.subarray(8, 12).toString('latin1') === 'WEBP') return { mime: 'image/webp', ext: 'webp' };
  return null;
}

export const serializeFile = (f) => ({
  id: f.id,
  purpose: f.purpose,
  mimeType: f.mimeType,
  sizeBytes: f.sizeBytes,
  createdAt: f.createdAt.toISOString(),
});

export async function uploadImage(ctx, userId, purpose, body) {
  if (!Buffer.isBuffer(body) || body.length === 0) throw badRequest('EMPTY_FILE', 'Send the image bytes as the request body.');
  if (body.length > env.UPLOAD_MAX_BYTES) throw new AppError(413, 'PAYLOAD_TOO_LARGE', `Images can be at most ${Math.round(env.UPLOAD_MAX_BYTES / 1024 / 1024)} MB.`);
  const type = sniffImage(body);
  if (!type) throw badRequest('UNSUPPORTED_FILE_TYPE', 'Only JPEG, PNG or WebP images are accepted.');
  const id = newId();
  const storageKey = `${ctx.businessId}/${id}.${type.ext}`;
  await storage().put(storageKey, body);
  const file = await prisma.fileAttachment.create({
    data: {
      id,
      businessId: ctx.businessId,
      uploadedById: userId,
      purpose,
      storageKey,
      mimeType: type.mime,
      sizeBytes: body.length,
      sha256: createHash('sha256').update(body).digest('hex'),
      status: 'READY',
    },
  });
  return serializeFile(file);
}

export async function readFile(ctx, fileId) {
  const file = await prisma.fileAttachment.findFirst({ where: { id: fileId, businessId: ctx.businessId, status: 'READY', deletedAt: null } });
  if (!file) throw notFound('File');
  const data = await storage().get(file.storageKey);
  if (!data) throw notFound('File');
  return { file, data };
}

/** A product may only point at a ready product image of the same business. */
export async function assertImageFile(tx, businessId, fileId) {
  const f = await tx.fileAttachment.findFirst({ where: { id: fileId, businessId, purpose: 'PRODUCT_IMAGE', status: 'READY', deletedAt: null }, select: { id: true } });
  if (!f) throw notFound('Image');
}
