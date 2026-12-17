import * as authService from '../services/authService.js';
import * as userService from '../services/userService.js';
import { requestMeta } from '../middleware/requestId.js';
import { send } from '../utils/respond.js';
import { serializeUser } from '../utils/serializers.js';
import * as memberService from '../services/memberService.js';

export const register = async (req, res) => send(res, 201, await authService.register(req.valid.body, requestMeta(req)));
export const login = async (req, res) => send(res, 200, await authService.login(req.valid.body, requestMeta(req)));
export const refresh = async (req, res) => send(res, 200, await authService.refresh(req.valid.body, requestMeta(req)));

export async function logout(req, res) {
  await authService.logout(req.auth.userId, req.valid.body.refreshToken, requestMeta(req));
  res.status(204).end();
}

export async function logoutAll(req, res) {
  await authService.logoutAll(req.auth.userId, requestMeta(req));
  res.status(204).end();
}

export async function verifyEmail(req, res) {
  await authService.verifyEmail(req.auth.user, req.valid.body.code, requestMeta(req));
  res.status(204).end();
}

export async function resendVerification(req, res) {
  await authService.resendVerification(req.auth.user);
  res.status(202).end();
}

export async function forgotPassword(req, res) {
  await authService.forgotPassword(req.valid.body.email, requestMeta(req));
  res.status(202).end();
}

export async function resetPassword(req, res) {
  await authService.resetPassword(req.valid.body, requestMeta(req));
  res.status(204).end();
}

// ── /me ──
export const getMe = async (req, res) =>
  send(res, 200, { user: serializeUser(req.auth.user), businesses: await authService.listBusinesses(req.auth.userId) });

export const updateMe = async (req, res) => send(res, 200, await userService.updateProfile(req.auth.user, req.valid.body, requestMeta(req)));

export const changePassword = async (req, res) =>
  send(res, 200, await authService.changePassword(req.auth.user, req.valid.body, requestMeta(req)));

export const deleteMe = async (req, res) =>
  send(res, 202, await authService.requestAccountDeletion(req.auth.user, req.valid.body.password, requestMeta(req)));

export const registerDevice = async (req, res) => send(res, 200, await userService.registerDevice(req.auth.userId, req.valid.body));

export const listMyInvitations = async (req, res) => send(res, 200, await memberService.listMyInvitations(req.auth.user));

export const acceptInvitation = async (req, res) =>
  send(res, 200, await memberService.acceptInvitation(req.auth.user, req.valid.params.invitationId, requestMeta(req)));
