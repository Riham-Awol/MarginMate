import { z } from '../openapi/registry.js';
import { SUPPORTED_LOCALES } from '../utils/currency.js';

// A short list of very common passwords; length rules do the rest.
const COMMON = new Set(['password', 'password1', '12345678', '123456789', '1234567890', 'qwertyui', 'qwerty123', 'iloveyou', 'abcd1234', '11111111', '00000000', 'marginmate', 'ethiopia1', 'addisababa']);

export const email = z
  .string()
  .trim()
  .toLowerCase()
  .max(254)
  .email('Enter a valid email address')
  .openapi({ example: 'hana@example.com' });

export const password = z
  .string()
  .min(8, 'Use at least 8 characters')
  .max(128, 'Use at most 128 characters')
  .refine((p) => !COMMON.has(p.toLowerCase()), 'This password is too common')
  .openapi({ example: 'correct-horse-battery' });

export const deviceId = z.string().trim().min(8).max(64).regex(/^[A-Za-z0-9._:-]+$/, 'Invalid device id');
export const locale = z.enum(SUPPORTED_LOCALES);
export const phone = z.string().trim().min(7).max(32).regex(/^\+?[0-9 ()-]+$/, 'Enter a valid phone number');
const name = z.string().trim().min(2, 'Enter your name').max(120);

export const registerBody = z
  .object({ fullName: name, email, password, phone: phone.optional(), preferredLocale: locale.default('en'), deviceId })
  .strict()
  .openapi('RegisterRequest');

export const loginBody = z
  .object({ email, password: z.string().min(1).max(128), deviceId })
  .strict()
  .openapi('LoginRequest');

export const refreshBody = z.object({ refreshToken: z.string().min(20).max(200), deviceId }).strict().openapi('RefreshRequest');
export const logoutBody = z.object({ refreshToken: z.string().min(20).max(200) }).strict();
export const code = z.string().trim().regex(/^\d{6}$/, 'Enter the 6-digit code').openapi({ example: '482913' });
export const verifyEmailBody = z.object({ code }).strict();
export const forgotPasswordBody = z.object({ email }).strict();
export const resetPasswordBody = z.object({ email, code, newPassword: password }).strict().openapi('ResetPasswordRequest');
export const changePasswordBody = z.object({ currentPassword: z.string().min(1).max(128), newPassword: password, deviceId }).strict();
export const deleteAccountBody = z.object({ password: z.string().min(1).max(128) }).strict();

export const updateProfileBody = z
  .object({ fullName: name.optional(), phone: phone.nullable().optional(), preferredLocale: locale.optional() })
  .strict()
  .refine((v) => Object.keys(v).length > 0, 'Provide at least one field to update');

export const deviceBody = z
  .object({
    deviceId,
    platform: z.enum(['android', 'ios', 'web']).default('android'),
    appVersion: z.string().max(20).optional(),
    fcmToken: z.string().max(512).optional(),
  })
  .strict();

// ── Response schemas (documentation) ──
export const UserSchema = z
  .object({
    id: z.string().uuid(),
    email: z.string(),
    fullName: z.string(),
    phone: z.string().nullable(),
    preferredLocale: z.string(),
    emailVerified: z.boolean(),
    status: z.string(),
    deletionRequestedAt: z.string().nullable(),
    createdAt: z.string(),
  })
  .openapi('User');

export const SessionSchema = z
  .object({
    accessToken: z.string(),
    accessTokenExpiresIn: z.number().int(),
    refreshToken: z.string(),
    refreshTokenExpiresAt: z.string(),
    tokenType: z.literal('Bearer'),
  })
  .openapi('Session');

export const AuthResultSchema = SessionSchema.extend({
  user: UserSchema,
  businesses: z.array(z.object({ id: z.string().uuid(), name: z.string(), baseCurrency: z.string(), role: z.string() })),
}).openapi('AuthResult');

export const InvitationSchema = z
  .object({ id: z.string().uuid(), businessId: z.string().uuid(), businessName: z.string(), role: z.string(), invitedByName: z.string().nullable(), expiresAt: z.string() })
  .openapi('Invitation');

export const DeviceSchema = z
  .object({ deviceId: z.string(), platform: z.string().nullable(), appVersion: z.string().nullable(), orderNumberPrefix: z.string(), lastSeenAt: z.string() })
  .openapi('Device');
