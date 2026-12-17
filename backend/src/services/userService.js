import { prisma } from '../db/prisma.js';
import { newId } from '../utils/ids.js';
import { randomCode } from '../utils/crypto.js';
import { serializeUser } from '../utils/serializers.js';
import { audit } from './auditService.js';

export async function updateProfile(user, changes, meta) {
  const updated = await prisma.user.update({ where: { id: user.id }, data: changes });
  await audit({
    actorUserId: user.id,
    action: 'user.update',
    entityType: 'user',
    entityId: user.id,
    before: Object.fromEntries(Object.keys(changes).map((k) => [k, user[k]])),
    after: changes,
    meta,
  });
  return serializeUser(updated);
}

/**
 * Registers or refreshes a device. Each device gets a short, globally unique prefix used for
 * offline order numbers (e.g. "K7QD-0042"), so numbers never collide between devices.
 */
export async function registerDevice(userId, { deviceId, platform, appVersion, fcmToken }) {
  const existing = await prisma.device.findUnique({ where: { userId_deviceId: { userId, deviceId } } });
  if (existing) {
    const d = await prisma.device.update({
      where: { id: existing.id },
      data: { platform, appVersion, fcmToken: fcmToken ?? existing.fcmToken, lastSeenAt: new Date() },
    });
    return serializeDevice(d);
  }
  for (let attempt = 0; attempt < 5; attempt += 1) {
    try {
      const d = await prisma.device.create({
        data: { id: newId(), userId, deviceId, platform, appVersion, fcmToken, orderNumberPrefix: randomCode(4) },
      });
      return serializeDevice(d);
    } catch (err) {
      if (err?.code !== 'P2002') throw err;
      // Prefix collision (or concurrent registration of the same device): retry / return existing.
      const raced = await prisma.device.findUnique({ where: { userId_deviceId: { userId, deviceId } } });
      if (raced) return serializeDevice(raced);
    }
  }
  throw new Error('Could not allocate a device prefix');
}

const serializeDevice = (d) => ({
  deviceId: d.deviceId,
  platform: d.platform,
  appVersion: d.appVersion,
  orderNumberPrefix: d.orderNumberPrefix,
  lastSeenAt: d.lastSeenAt.toISOString(),
});
