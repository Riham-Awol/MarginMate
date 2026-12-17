import { Router } from 'express';
import { z } from '../../openapi/registry.js';
import * as c from '../../controllers/authController.js';
import * as v from '../../validators/authValidators.js';
import { defineRoute } from '../define.js';
import { codeEmailLimiter, loginIpLimiter, loginLimiter, registerLimiter } from '../../middleware/rateLimit.js';
import { uuid } from '../../openapi/common.js';

export const authRouter = Router();
const tags = ['Auth'];
const r = (spec) => defineRoute(authRouter, { tags, ...spec });

r({ method: 'post', path: '/auth/register', summary: 'Create an account', auth: false, limiters: [registerLimiter], request: { body: v.registerBody }, response: { status: 201, data: v.AuthResultSchema }, errors: [409, 429], handler: c.register });
r({ method: 'post', path: '/auth/login', summary: 'Sign in', auth: false, limiters: [loginIpLimiter, loginLimiter], request: { body: v.loginBody }, response: { data: v.AuthResultSchema }, errors: [401, 403, 429], handler: c.login });
r({ method: 'post', path: '/auth/refresh', summary: 'Rotate the refresh token', description: 'Each refresh token works once. Re-using a rotated token signs out every session descended from it.', auth: false, limiters: [loginIpLimiter], request: { body: v.refreshBody }, response: { data: v.SessionSchema }, errors: [401], handler: c.refresh });
r({ method: 'post', path: '/auth/logout', summary: 'Sign out this device', request: { body: v.logoutBody }, response: { status: 204 }, handler: c.logout });
r({ method: 'post', path: '/auth/logout-all', summary: 'Sign out every device', response: { status: 204 }, handler: c.logoutAll });
r({ method: 'post', path: '/auth/verify-email', summary: 'Confirm email with the 6-digit emailed code', description: 'After 5 wrong codes the code stops working; request a new one.', request: { body: v.verifyEmailBody }, response: { status: 204 }, errors: [409], handler: c.verifyEmail });
r({ method: 'post', path: '/auth/resend-verification', summary: 'Send the verification email again', response: { status: 202 }, errors: [409], handler: c.resendVerification });
r({ method: 'post', path: '/auth/forgot-password', summary: 'Request a password reset email', description: 'Always returns 202, whether or not the email has an account.', auth: false, limiters: [loginIpLimiter, loginLimiter, codeEmailLimiter], request: { body: v.forgotPasswordBody }, response: { status: 202 }, errors: [429], handler: c.forgotPassword });
r({ method: 'post', path: '/auth/reset-password', summary: 'Set a new password with the 6-digit emailed code', description: 'Signs out every device. After 5 wrong codes the code stops working.', auth: false, limiters: [loginIpLimiter, loginLimiter], request: { body: v.resetPasswordBody }, response: { status: 204 }, handler: c.resetPassword });

const meTags = ['Profile'];
r({ tags: meTags, method: 'get', path: '/me', summary: 'Current user and their businesses', response: { data: z.object({ user: v.UserSchema, businesses: z.array(z.any()) }) }, handler: c.getMe });
r({ tags: meTags, method: 'patch', path: '/me', summary: 'Update profile', request: { body: v.updateProfileBody }, response: { data: v.UserSchema }, handler: c.updateMe });
r({ tags: meTags, method: 'post', path: '/me/change-password', summary: 'Change password', description: 'Signs out other devices and returns a fresh session for this one.', request: { body: v.changePasswordBody }, response: { data: v.SessionSchema }, handler: c.changePassword });
r({ tags: meTags, method: 'post', path: '/me/devices', summary: 'Register this device (and push token)', request: { body: v.deviceBody }, response: { data: v.DeviceSchema }, handler: c.registerDevice });
r({ tags: ['Staff'], method: 'get', path: '/me/invitations', summary: 'Pending staff invitations for my email', response: { data: z.array(v.InvitationSchema) }, handler: c.listMyInvitations });
r({ tags: ['Staff'], method: 'post', path: '/me/invitations/:invitationId/accept', summary: 'Accept a staff invitation (email must be verified)', request: { params: z.object({ invitationId: uuid }) }, response: { data: z.object({ businessId: z.string().uuid(), businessName: z.string(), role: z.string(), memberId: z.string().uuid() }) }, errors: [403, 404, 409], handler: c.acceptInvitation });
r({ tags: meTags, method: 'delete', path: '/me', summary: 'Request account deletion', description: 'Signs out everywhere. Signing in again within the grace period cancels the request.', request: { body: v.deleteAccountBody }, response: { status: 202, data: v.UserSchema }, handler: c.deleteMe });
