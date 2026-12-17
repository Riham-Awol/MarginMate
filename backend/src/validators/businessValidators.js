import { z } from '../openapi/registry.js';
import { uuid, paginationQuery } from '../openapi/common.js';
import { isValidTimezone, SUPPORTED_CURRENCIES } from '../utils/currency.js';
import { email, locale, phone } from './authValidators.js';
import { PERMISSIONS } from '../config/permissions.js';

export const BUSINESS_TYPES = ['CLOTHING', 'COSMETICS', 'PERFUME', 'SHOES_BAGS', 'ELECTRONICS', 'RETAIL_SHOP', 'FOOD', 'HOME_BUSINESS', 'OTHER'];

const currency = z.enum(Object.keys(SUPPORTED_CURRENCIES));
const timezone = z.string().max(64).refine(isValidTimezone, 'Unknown timezone');

export const settingsSchema = z
  .object({
    allowBackorder: z.boolean(),
    weekStartsOn: z.number().int().min(0).max(6),
    receiptFooter: z.string().max(300).nullable(),
    currencySymbolStyle: z.enum(['code', 'symbol']),
  })
  .partial()
  .strict();

export const businessIdParams = z.object({ businessId: uuid });

export const createBusinessBody = z
  .object({
    id: uuid.optional().openapi({ description: 'Optional client-generated UUID; makes creation safe to retry.' }),
    name: z.string().trim().min(2).max(120),
    businessType: z.enum(BUSINESS_TYPES),
    countryCode: z.string().length(2).toUpperCase().openapi({ example: 'ET' }),
    baseCurrency: currency.optional().openapi({ description: 'Defaults from country (ET → ETB).' }),
    timezone: timezone.optional(),
    defaultLocale: locale.optional(),
    phone: phone.optional(),
    email: email.optional(),
    address: z.string().trim().max(500).optional(),
    settings: settingsSchema.optional(),
  })
  .strict()
  .openapi('CreateBusinessRequest');

export const updateBusinessBody = z
  .object({
    version: z.number().int().positive(),
    name: z.string().trim().min(2).max(120).optional(),
    businessType: z.enum(BUSINESS_TYPES).optional(),
    baseCurrency: currency.optional().openapi({ description: 'Affects only new transactions. History is never converted.' }),
    timezone: timezone.optional(),
    defaultLocale: locale.optional(),
    phone: phone.nullable().optional(),
    email: email.nullable().optional(),
    address: z.string().trim().max(500).nullable().optional(),
    logoFileId: uuid.nullable().optional(),
    settings: settingsSchema.optional(),
  })
  .strict()
  .openapi('UpdateBusinessRequest');

export const BusinessSchema = z
  .object({
    id: z.string().uuid(),
    name: z.string(),
    businessType: z.string(),
    countryCode: z.string(),
    baseCurrency: z.string(),
    timezone: z.string(),
    defaultLocale: z.string(),
    logoFileId: z.string().nullable(),
    phone: z.string().nullable(),
    email: z.string().nullable(),
    address: z.string().nullable(),
    settings: z.record(z.string(), z.any()),
    ownerUserId: z.string().uuid(),
    version: z.number().int(),
    createdAt: z.string(),
    updatedAt: z.string(),
  })
  .openapi('Business');

export const BusinessWithRoleSchema = BusinessSchema.extend({ role: z.enum(['OWNER', 'MANAGER', 'STAFF']) }).openapi('BusinessWithRole');

export const BusinessContextSchema = BusinessSchema.extend({
  myRole: z.string(),
  myPermissions: z.array(z.string()),
}).openapi('BusinessContext');

// ── Members ──
const permissionOverrides = z
  .object({ grant: z.array(z.enum(PERMISSIONS)).max(50).optional(), revoke: z.array(z.enum(PERMISSIONS)).max(50).optional() })
  .strict();

export const memberParams = businessIdParams.extend({ memberId: uuid });

export const inviteMemberBody = z
  .object({ email, role: z.enum(['MANAGER', 'STAFF']), permissions: permissionOverrides.optional() })
  .strict()
  .openapi('InviteMemberRequest');

export const updateMemberBody = z
  .object({ version: z.number().int().positive(), role: z.enum(['MANAGER', 'STAFF']).optional(), permissions: permissionOverrides.optional() })
  .strict()
  .refine((v) => v.role || v.permissions, 'Provide role or permissions');

export const listMembersQuery = z.object({ includeRemoved: z.enum(['true', 'false']).default('false').transform((v) => v === 'true') });

export const MemberSchema = z
  .object({
    id: z.string().uuid(),
    businessId: z.string().uuid(),
    userId: z.string().uuid().nullable(),
    fullName: z.string().nullable(),
    email: z.string().nullable(),
    role: z.string(),
    permissions: z.any(),
    status: z.string(),
    inviteExpiresAt: z.string().nullable(),
    joinedAt: z.string().nullable(),
    removedAt: z.string().nullable(),
    version: z.number().int(),
    createdAt: z.string(),
  })
  .openapi('Member');

// ── Payment methods ──
const methodType = z.enum(['CASH', 'BANK_TRANSFER', 'MOBILE_MONEY', 'CARD', 'OTHER']);
export const paymentMethodParams = businessIdParams.extend({ paymentMethodId: uuid });
export const createPaymentMethodBody = z
  .object({ id: uuid.optional(), name: z.string().trim().min(1).max(60), type: methodType, sortOrder: z.number().int().min(0).max(1000).optional() })
  .strict()
  .openapi('CreatePaymentMethodRequest');
export const updatePaymentMethodBody = z
  .object({
    version: z.number().int().positive(),
    name: z.string().trim().min(1).max(60).optional(),
    type: methodType.optional(),
    isActive: z.boolean().optional(),
    sortOrder: z.number().int().min(0).max(1000).optional(),
  })
  .strict();
export const listPaymentMethodsQuery = z.object({ includeInactive: z.enum(['true', 'false']).default('false').transform((v) => v === 'true') });
export const PaymentMethodSchema = z
  .object({ id: z.string().uuid(), name: z.string(), type: methodType, isActive: z.boolean(), sortOrder: z.number().int(), version: z.number().int(), updatedAt: z.string() })
  .openapi('PaymentMethod');

// ── Plans & entitlements ──
export const plansQuery = z.object({ region: z.enum(['ET', 'INTL']).default('ET') });
export const PlanSchema = z
  .object({
    code: z.string(),
    name: z.string(),
    description: z.string().nullable(),
    trialDays: z.number().int(),
    entitlements: z.any(),
    prices: z.array(z.object({ id: z.string().uuid(), currency: z.string(), amount: z.string(), interval: z.string(), region: z.string() })),
  })
  .openapi('Plan');
export const EntitlementsSchema = z
  .object({
    planCode: z.string(),
    planName: z.string(),
    subscriptionStatus: z.string().nullable(),
    maxActiveProducts: z.number().int().nullable(),
    maxStaff: z.number().int().nullable(),
    maxLocations: z.number().int().nullable(),
    maxDevices: z.number().int().nullable(),
    historyDays: z.number().int().nullable(),
    features: z.record(z.string(), z.boolean()),
    usage: z.object({ activeProducts: z.number().int(), staff: z.number().int(), locations: z.number().int() }),
  })
  .openapi('Entitlements');

// ── Audit ──
export const auditQuery = paginationQuery.extend({
  action: z.string().max(60).optional(),
  entityType: z.string().max(40).optional(),
  actorUserId: uuid.optional(),
});
export const AuditLogSchema = z
  .object({ id: z.string().uuid(), actorUserId: z.string().nullable(), action: z.string(), entityType: z.string().nullable(), entityId: z.string().nullable(), before: z.any(), after: z.any(), createdAt: z.string() })
  .openapi('AuditLog');
