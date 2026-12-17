import { prisma, withTransaction } from '../db/prisma.js';
import { newId } from '../utils/ids.js';
import { randomToken } from '../utils/crypto.js';
import { AppError, badRequest, conflict, forbidden, notFound, planLimit, versionConflict } from '../utils/errors.js';
import { serializeMember } from '../utils/serializers.js';
import { PERMISSIONS } from '../config/permissions.js';
import { hashSecret } from './tokenService.js';
import { getEntitlements } from './entitlementService.js';
import { audit } from './auditService.js';
import { recordChange } from './changeLogService.js';
import { appLink, sendEmail } from './emailService.js';

const INVITE_TTL_MS = 7 * 86_400_000;

export async function listMembers(businessId, { includeRemoved = false } = {}) {
  const members = await prisma.businessMember.findMany({
    where: { businessId, ...(includeRemoved ? {} : { status: { not: 'REMOVED' } }) },
    include: { user: true },
    orderBy: [{ role: 'asc' }, { createdAt: 'asc' }],
  });
  return members.map(serializeMember);
}

function assertValidOverrides(permissions) {
  const all = [...(permissions?.grant ?? []), ...(permissions?.revoke ?? [])];
  const unknown = all.filter((p) => !PERMISSIONS.includes(p));
  if (unknown.length) throw badRequest('UNKNOWN_PERMISSION', 'Unknown permission.', { unknown });
}

/** Invites a staff member by email. Requires the `staff` feature and a free staff seat. */
export async function inviteMember(ctx, inviter, { email, role, permissions }, meta, tx) {
  assertValidOverrides(permissions);
  const ent = await getEntitlements(ctx.businessId, tx);
  if (!ent.features.staff) {
    throw new AppError(403, 'FEATURE_NOT_IN_PLAN', 'Staff accounts are part of the Business plan.', { feature: 'staff', requiredPlan: 'BUSINESS' });
  }
  // Lock the business row so two concurrent invites cannot both take the last seat.
  await tx.$queryRaw`SELECT id FROM businesses WHERE id = ${ctx.businessId}::uuid FOR UPDATE`;
  const seats = await tx.businessMember.count({
    where: { businessId: ctx.businessId, role: { not: 'OWNER' }, status: { in: ['ACTIVE', 'INVITED'] } },
  });
  if (ent.maxStaff !== null && seats >= ent.maxStaff) throw planLimit(`${ent.maxStaff} staff members`, { limit: ent.maxStaff, used: seats });

  const existingUser = await tx.user.findUnique({ where: { email } });
  if (existingUser) {
    const m = await tx.businessMember.findUnique({
      where: { businessId_userId: { businessId: ctx.businessId, userId: existingUser.id } },
    });
    if (m?.status === 'ACTIVE') throw conflict('ALREADY_MEMBER', 'This person is already a member of the business.');
  }
  const pending = await tx.businessMember.findFirst({ where: { businessId: ctx.businessId, invitedEmail: email, status: 'INVITED' } });
  if (pending) throw conflict('ALREADY_INVITED', 'This email already has a pending invitation.');

  const token = randomToken(32);
  const member = await tx.businessMember.create({
    data: {
      id: newId(),
      businessId: ctx.businessId,
      invitedEmail: email,
      role,
      permissions: permissions ?? {},
      status: 'INVITED',
      invitedById: inviter.id,
      inviteTokenHash: hashSecret(token),
      inviteExpiresAt: new Date(Date.now() + INVITE_TTL_MS),
    },
  });
  await recordChange(tx, ctx.businessId, 'business_member', member.id);
  await audit({ businessId: ctx.businessId, actorUserId: inviter.id, action: 'member.invite', entityType: 'business_member', entityId: member.id, after: { email, role, permissions }, meta }, tx);

  // Email is sent after commit by the caller (see `afterCommit`), so a rollback never sends a live link.
  const afterCommit = () =>
    sendEmail({
      to: email,
      template: 'staffInvite',
      locale: existingUser?.preferredLocale ?? ctx.business.defaultLocale,
      params: { inviterName: inviter.fullName, businessName: ctx.business.name, role: role.toLowerCase(), link: appLink('/invitations/accept', token) },
    });
  return { member: serializeMember(member), afterCommit };
}

export async function acceptInvitation(user, token, meta) {
  return withTransaction(async (tx) => {
    const invite = await tx.businessMember.findUnique({ where: { inviteTokenHash: hashSecret(token) }, include: { business: true } });
    if (!invite || invite.status !== 'INVITED' || !invite.inviteExpiresAt || invite.inviteExpiresAt <= new Date() || invite.business.deletedAt) {
      throw badRequest('INVALID_TOKEN', 'This invitation is invalid or has expired. Ask the owner to invite you again.');
    }
    if (invite.invitedEmail.toLowerCase() !== user.email.toLowerCase()) {
      throw forbidden('This invitation was sent to a different email address. Sign in with that email to accept it.');
    }
    const previous = await tx.businessMember.findUnique({ where: { businessId_userId: { businessId: invite.businessId, userId: user.id } } });
    if (previous?.status === 'ACTIVE') throw conflict('ALREADY_MEMBER', 'You are already a member of this business.');

    let member;
    const accepted = { role: invite.role, permissions: invite.permissions, status: 'ACTIVE', joinedAt: new Date(), removedAt: null, invitedById: invite.invitedById };
    if (previous) {
      // Re-joining after removal: reuse the original membership row (unique per business+user).
      await tx.businessMember.delete({ where: { id: invite.id } });
      member = await tx.businessMember.update({
        where: { id: previous.id },
        data: { ...accepted, invitedEmail: null, inviteTokenHash: null, inviteExpiresAt: null, version: { increment: 1 } },
      });
      await recordChange(tx, invite.businessId, 'business_member', invite.id, 'DELETE');
    } else {
      member = await tx.businessMember.update({
        where: { id: invite.id },
        data: { ...accepted, userId: user.id, inviteTokenHash: null, version: { increment: 1 } },
      });
    }
    await recordChange(tx, invite.businessId, 'business_member', member.id);
    await audit({ businessId: invite.businessId, actorUserId: user.id, action: 'member.join', entityType: 'business_member', entityId: member.id, meta }, tx);
    return { businessId: invite.businessId, businessName: invite.business.name, role: member.role, memberId: member.id };
  });
}

async function loadMember(tx, businessId, memberId) {
  const m = await tx.businessMember.findFirst({ where: { id: memberId, businessId }, include: { user: true } });
  if (!m || m.status === 'REMOVED') throw notFound('Member');
  return m;
}

export async function updateMember(ctx, actorUserId, memberId, { role, permissions, version }, meta) {
  if (permissions) assertValidOverrides(permissions);
  return withTransaction(async (tx) => {
    const m = await loadMember(tx, ctx.businessId, memberId);
    if (m.role === 'OWNER') throw forbidden("The owner's role cannot be changed.");
    const data = { version: { increment: 1 } };
    if (role) data.role = role;
    if (permissions) data.permissions = permissions;
    const { count } = await tx.businessMember.updateMany({ where: { id: m.id, version }, data });
    if (count !== 1) throw versionConflict(m.version);
    const after = await tx.businessMember.findUniqueOrThrow({ where: { id: m.id }, include: { user: true } });
    await recordChange(tx, ctx.businessId, 'business_member', m.id);
    await audit({ businessId: ctx.businessId, actorUserId, action: 'member.update', entityType: 'business_member', entityId: m.id, before: { role: m.role, permissions: m.permissions }, after: { role: after.role, permissions: after.permissions }, meta }, tx);
    return serializeMember(after);
  });
}

/** Removes a member (or cancels an invitation). Access ends immediately. */
export async function removeMember(ctx, actorUserId, memberId, meta) {
  return withTransaction(async (tx) => {
    const m = await loadMember(tx, ctx.businessId, memberId);
    if (m.role === 'OWNER') throw forbidden('The owner cannot be removed.');
    const after = await tx.businessMember.update({
      where: { id: m.id },
      data: { status: 'REMOVED', removedAt: new Date(), inviteTokenHash: null, version: { increment: 1 } },
      include: { user: true },
    });
    await recordChange(tx, ctx.businessId, 'business_member', m.id);
    await audit({ businessId: ctx.businessId, actorUserId, action: m.status === 'INVITED' ? 'member.invite_cancel' : 'member.remove', entityType: 'business_member', entityId: m.id, before: { status: m.status, role: m.role }, meta }, tx);
    return serializeMember(after);
  });
}
