import { Router } from 'express';
import { z } from '../../openapi/registry.js';
import * as c from '../../controllers/businessController.js';
import * as v from '../../validators/businessValidators.js';
import { tokenBody } from '../../validators/authValidators.js';
import { defineRoute } from '../define.js';

export const businessRouter = Router();
const r = (spec) => defineRoute(businessRouter, spec);
const B = '/businesses/:businessId';

// Businesses
let tags = ['Businesses'];
r({ tags, method: 'post', path: '/businesses', summary: 'Create a business (onboarding)', description: 'Creates the owner membership, a default stock location, default payment methods and a Free subscription. Retrying with the same `id` returns the existing business (200).', request: { body: v.createBusinessBody }, response: { status: 201, data: v.BusinessSchema }, errors: [403, 409], handler: c.createBusiness });
r({ tags, method: 'get', path: '/businesses', summary: 'Businesses I belong to', response: { data: z.array(v.BusinessWithRoleSchema) }, handler: c.listBusinesses });
r({ tags, method: 'get', path: B, summary: 'Get a business', business: true, request: { params: v.businessIdParams }, response: { data: v.BusinessContextSchema }, handler: c.getBusiness });
r({ tags, method: 'patch', path: B, summary: 'Update business profile & settings', business: true, permissions: ['business.manage'], request: { params: v.businessIdParams, body: v.updateBusinessBody }, response: { data: v.BusinessSchema }, errors: [409], handler: c.updateBusiness });

// Staff
tags = ['Staff'];
r({ tags, method: 'get', path: `${B}/members`, summary: 'List members and pending invitations', business: true, permissions: ['business.read'], request: { params: v.businessIdParams, query: v.listMembersQuery }, response: { data: z.array(v.MemberSchema) }, handler: c.listMembers });
r({ tags, method: 'post', path: `${B}/members`, summary: 'Invite a staff member (Business plan)', business: true, permissions: ['staff.manage'], idempotent: true, request: { params: v.businessIdParams, body: v.inviteMemberBody }, response: { status: 201, data: v.MemberSchema }, errors: [409], handler: c.inviteMember });
r({ tags, method: 'patch', path: `${B}/members/:memberId`, summary: 'Change role or permissions', business: true, permissions: ['staff.manage'], request: { params: v.memberParams, body: v.updateMemberBody }, response: { data: v.MemberSchema }, errors: [409], handler: c.updateMember });
r({ tags, method: 'delete', path: `${B}/members/:memberId`, summary: 'Remove a member or cancel an invitation', business: true, permissions: ['staff.manage'], request: { params: v.memberParams }, response: { data: v.MemberSchema }, handler: c.removeMember });
r({ tags, method: 'post', path: '/invitations/accept', summary: 'Accept a staff invitation', description: 'The signed-in user must have the invited email address.', request: { body: tokenBody }, response: { data: z.object({ businessId: z.string().uuid(), businessName: z.string(), role: z.string(), memberId: z.string().uuid() }) }, errors: [403, 409], handler: c.acceptInvitation });

// Payment methods
tags = ['Payment methods'];
r({ tags, method: 'get', path: `${B}/payment-methods`, summary: 'List payment methods', business: true, request: { params: v.businessIdParams, query: v.listPaymentMethodsQuery }, response: { data: z.array(v.PaymentMethodSchema) }, handler: c.listPaymentMethods });
r({ tags, method: 'post', path: `${B}/payment-methods`, summary: 'Add a payment method', business: true, permissions: ['settings.manage'], idempotent: true, request: { params: v.businessIdParams, body: v.createPaymentMethodBody }, response: { status: 201, data: v.PaymentMethodSchema }, errors: [409], handler: c.createPaymentMethod });
r({ tags, method: 'patch', path: `${B}/payment-methods/:paymentMethodId`, summary: 'Rename, reorder or deactivate a payment method', business: true, permissions: ['settings.manage'], request: { params: v.paymentMethodParams, body: v.updatePaymentMethodBody }, response: { data: v.PaymentMethodSchema }, errors: [409], handler: c.updatePaymentMethod });

// Subscriptions (catalogue + entitlements; checkout arrives in Phase 8)
tags = ['Subscriptions'];
r({ tags, method: 'get', path: '/subscription-plans', summary: 'Plan catalogue', auth: false, request: { query: v.plansQuery }, response: { data: z.array(v.PlanSchema) }, handler: c.listSubscriptionPlans });
r({ tags, method: 'get', path: `${B}/entitlements`, summary: 'Effective plan limits, features and usage', business: true, request: { params: v.businessIdParams }, response: { data: v.EntitlementsSchema }, handler: c.getBusinessEntitlements });

// Audit log
tags = ['Audit'];
r({ tags, method: 'get', path: `${B}/audit-logs`, summary: 'Audit trail of sensitive actions', business: true, permissions: ['audit.read'], request: { params: v.businessIdParams, query: v.auditQuery }, response: { data: z.array(v.AuditLogSchema) }, handler: c.listAuditLogs });
