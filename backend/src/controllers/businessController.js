import * as businessService from '../services/businessService.js';
import * as memberService from '../services/memberService.js';
import * as paymentMethodService from '../services/paymentMethodService.js';
import { getEntitlements, getUsage } from '../services/entitlementService.js';
import { listPlans } from '../services/planService.js';
import { sendIdempotent } from '../services/idempotencyService.js';
import { prisma } from '../db/prisma.js';
import { requestMeta } from '../middleware/requestId.js';
import { send } from '../utils/respond.js';
import { serializeAuditLog, serializeBusiness } from '../utils/serializers.js';
import { keysetWhere, pageResult } from '../utils/pagination.js';
import { featureNotInPlan } from '../utils/errors.js';
import { lowestPlanWith } from '../config/plans.js';

// ── Businesses ──
export async function createBusiness(req, res) {
  const { business, created } = await businessService.createBusiness(req.auth.user, req.valid.body, requestMeta(req));
  send(res, created ? 201 : 200, business);
}

export const listBusinesses = async (req, res) => send(res, 200, await businessService.listMyBusinesses(req.auth.userId));

export const getBusiness = (req, res) =>
  send(res, 200, { ...serializeBusiness(req.ctx.business), myRole: req.ctx.role, myPermissions: [...req.ctx.permissions].sort() });

export const updateBusiness = async (req, res) =>
  send(res, 200, await businessService.updateBusiness(req.ctx, req.auth.userId, req.valid.body, requestMeta(req)));

// ── Members ──
export const listMembers = async (req, res) =>
  send(res, 200, await memberService.listMembers(req.ctx.businessId, { includeRemoved: req.valid.query.includeRemoved }));

export async function inviteMember(req, res) {
  let afterCommit;
  await sendIdempotent(req, res, 'member.invite', req.valid.body, async (tx) => {
    const r = await memberService.inviteMember(req.ctx, req.auth.user, req.valid.body, requestMeta(req), tx);
    afterCommit = r.afterCommit;
    return { status: 201, body: { data: r.member, meta: { requestId: req.id } } };
  });
  if (afterCommit) await afterCommit();
}

export const updateMember = async (req, res) =>
  send(res, 200, await memberService.updateMember(req.ctx, req.auth.userId, req.valid.params.memberId, req.valid.body, requestMeta(req)));

export const removeMember = async (req, res) =>
  send(res, 200, await memberService.removeMember(req.ctx, req.auth.userId, req.valid.params.memberId, requestMeta(req)));

export const acceptInvitation = async (req, res) =>
  send(res, 200, await memberService.acceptInvitation(req.auth.user, req.valid.body.token, requestMeta(req)));

// ── Payment methods ──
export const listPaymentMethods = async (req, res) =>
  send(res, 200, await paymentMethodService.listPaymentMethods(req.ctx.businessId, req.valid.query));

export const createPaymentMethod = (req, res) =>
  sendIdempotent(req, res, 'payment_method.create', req.valid.body, async (tx) => ({
    status: 201,
    body: { data: await paymentMethodService.createPaymentMethod(tx, req.ctx, req.auth.userId, req.valid.body, requestMeta(req)), meta: { requestId: req.id } },
  }));

export const updatePaymentMethod = async (req, res) =>
  send(res, 200, await paymentMethodService.updatePaymentMethod(req.ctx, req.auth.userId, req.valid.params.paymentMethodId, req.valid.body, requestMeta(req)));

// ── Plans & entitlements ──
export const listSubscriptionPlans = async (req, res) => send(res, 200, await listPlans(req.valid.query.region));

export async function getBusinessEntitlements(req, res) {
  const [ent, usage] = await Promise.all([req.ctx.entitlements(), getUsage(req.ctx.businessId)]);
  send(res, 200, { ...ent, usage });
}

// ── Audit log ──
export async function listAuditLogs(req, res) {
  const { limit, cursor, action, entityType, actorUserId } = req.valid.query;
  // Filtering by staff member is the "staff activity history" feature (Business plan).
  if (actorUserId && !(await req.ctx.entitlements()).features.staffActivity) throw featureNotInPlan('staffActivity', lowestPlanWith('staffActivity'));
  const rows = await prisma.auditLog.findMany({
    where: { businessId: req.ctx.businessId, ...(action && { action }), ...(entityType && { entityType }), ...(actorUserId && { actorUserId }), ...keysetWhere(cursor) },
    orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
    take: limit + 1,
  });
  const page = pageResult(rows, limit);
  send(res, 200, page.items.map(serializeAuditLog), { nextCursor: page.nextCursor });
}

export { getEntitlements };
