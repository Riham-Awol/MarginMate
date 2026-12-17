import { describe, expect, it } from 'vitest';
import { api, auth, codeFrom, deviceId, lastEmailTo, registerUser, uniqueEmail } from '../helpers/api.js';
import { prisma } from '../helpers/db.js';

const login = (email, password, did) => api().post('/api/v1/auth/login').send({ email, password, deviceId: did });
const refresh = (refreshToken, did) => api().post('/api/v1/auth/refresh').send({ refreshToken, deviceId: did });

describe('registration', () => {
  it('creates an account, returns a session and never exposes secrets', async () => {
    const email = uniqueEmail('Reg');
    const res = await api().post('/api/v1/auth/register').send({ fullName: 'Hana T', email: email.toUpperCase(), password: 'a-strong-password-1', deviceId: deviceId(), preferredLocale: 'am' });
    expect(res.status).toBe(201);
    expect(res.body.data.user).toMatchObject({ email: email.toLowerCase(), fullName: 'Hana T', emailVerified: false, preferredLocale: 'am' });
    expect(res.body.data.accessToken).toBeTruthy();
    expect(res.body.data.refreshToken).toBeTruthy();
    const raw = JSON.stringify(res.body);
    expect(raw).not.toMatch(/passwordHash|tokenHash|argon2/);

    const stored = await prisma.user.findUnique({ where: { email: email.toLowerCase() } });
    expect(stored.passwordHash).toMatch(/^\$argon2id\$/);
    const rt = await prisma.refreshToken.findFirst({ where: { userId: stored.id } });
    expect(rt.tokenHash).not.toBe(res.body.data.refreshToken);
    expect(lastEmailTo(email.toLowerCase(), 'verifyEmail').subject).toContain('ማረጋገጫ'); // Amharic template
  });

  it('rejects duplicate emails (case-insensitive)', async () => {
    const u = await registerUser();
    const res = await api().post('/api/v1/auth/register').send({ fullName: 'Other', email: u.email.toUpperCase(), password: 'another-password-9', deviceId: deviceId() });
    expect(res.status).toBe(409);
    expect(res.body.error.code).toBe('EMAIL_IN_USE');
  });

  it('validates input and rejects unknown fields', async () => {
    const res = await api().post('/api/v1/auth/register').send({ fullName: 'X', email: 'bad', password: 'password', deviceId: 'd', isAdmin: true });
    expect(res.status).toBe(400);
    const paths = res.body.error.details.map((d) => d.path);
    expect(paths).toEqual(expect.arrayContaining(['fullName', 'email', 'password', 'deviceId']));
    expect(res.body.error.details.some((d) => d.code === 'unrecognized_keys')).toBe(true);
  });
});

describe('login', () => {
  it('signs in with correct credentials and lists businesses', async () => {
    const u = await registerUser();
    const res = await login(u.email, u.password, deviceId());
    expect(res.status).toBe(200);
    expect(res.body.data.businesses).toEqual([]);
  });

  it('uses the same error for a wrong password and an unknown email', async () => {
    const u = await registerUser();
    const wrong = await login(u.email, 'wrong-password-123', deviceId());
    const unknown = await login(uniqueEmail('ghost'), 'wrong-password-123', deviceId());
    expect(wrong.status).toBe(401);
    expect(unknown.status).toBe(401);
    expect(wrong.body.error.code).toBe('INVALID_CREDENTIALS');
    expect(unknown.body.error.message).toBe(wrong.body.error.message);
  });

  it('rate-limits repeated attempts against one account', async () => {
    const u = await registerUser();
    const statuses = [];
    for (let i = 0; i < 7; i += 1) statuses.push((await login(u.email, 'wrong-password-123', 'rate-limit-device')).status);
    expect(statuses.slice(0, 5)).toEqual([401, 401, 401, 401, 401]);
    expect(statuses.at(-1)).toBe(429);
  });

  it('blocks disabled accounts', async () => {
    const u = await registerUser();
    await prisma.user.update({ where: { email: u.email }, data: { status: 'DISABLED' } });
    const res = await login(u.email, u.password, deviceId());
    expect(res.status).toBe(403);
    expect(res.body.error.code).toBe('ACCOUNT_DISABLED');
  });
});

describe('access tokens', () => {
  it('protects routes and rejects tampered tokens', async () => {
    expect((await api().get('/api/v1/me')).status).toBe(401);
    const u = await registerUser();
    expect((await api().get('/api/v1/me').set(auth(u))).status).toBe(200);
    const [h, p] = u.accessToken.split('.');
    const forged = `${h}.${p}.invalidsignature`;
    const res = await api().get('/api/v1/me').set('Authorization', `Bearer ${forged}`);
    expect(res.status).toBe(401);
  });

  it('stops working when the user is disabled', async () => {
    const u = await registerUser();
    await prisma.user.update({ where: { email: u.email }, data: { status: 'DISABLED' } });
    expect((await api().get('/api/v1/me').set(auth(u))).status).toBe(401);
  });
});

describe('refresh token rotation', () => {
  it('rotates tokens; each refresh token works once', async () => {
    const u = await registerUser();
    const first = await refresh(u.refreshToken, u.deviceId);
    expect(first.status).toBe(200);
    expect(first.body.data.refreshToken).not.toBe(u.refreshToken);
    const second = await refresh(first.body.data.refreshToken, u.deviceId);
    expect(second.status).toBe(200);
  });

  it('detects reuse of a rotated token and revokes the whole family', async () => {
    const u = await registerUser();
    const rotated = await refresh(u.refreshToken, u.deviceId);
    const stolenReplay = await refresh(u.refreshToken, u.deviceId);
    expect(stolenReplay.status).toBe(401);
    // The legitimate holder of the newest token is now signed out too.
    const legit = await refresh(rotated.body.data.refreshToken, u.deviceId);
    expect(legit.status).toBe(401);
    const user = await prisma.user.findUnique({ where: { email: u.email } });
    expect(await prisma.auditLog.count({ where: { actorUserId: user.id, action: 'auth.refresh_reuse_detected' } })).toBe(1);
  });

  it('binds refresh tokens to the device', async () => {
    const u = await registerUser();
    expect((await refresh(u.refreshToken, 'some-other-device')).status).toBe(401);
  });

  it('only one of two concurrent refreshes with the same token succeeds', async () => {
    const u = await registerUser();
    const results = await Promise.all([refresh(u.refreshToken, u.deviceId), refresh(u.refreshToken, u.deviceId)]);
    expect(results.map((r) => r.status).sort()).toEqual([200, 401]);
  });

  it('rejects expired tokens', async () => {
    const u = await registerUser();
    const user = await prisma.user.findUnique({ where: { email: u.email } });
    await prisma.refreshToken.updateMany({ where: { userId: user.id }, data: { expiresAt: new Date(Date.now() - 1000) } });
    expect((await refresh(u.refreshToken, u.deviceId)).status).toBe(401);
  });
});

describe('logout', () => {
  it('revokes the current device session', async () => {
    const u = await registerUser();
    expect((await api().post('/api/v1/auth/logout').set(auth(u)).send({ refreshToken: u.refreshToken })).status).toBe(204);
    expect((await refresh(u.refreshToken, u.deviceId)).status).toBe(401);
  });

  it('logout-all revokes every device', async () => {
    const u = await registerUser();
    const other = await login(u.email, u.password, 'second-device-001');
    expect((await api().post('/api/v1/auth/logout-all').set(auth(u))).status).toBe(204);
    expect((await refresh(u.refreshToken, u.deviceId)).status).toBe(401);
    expect((await refresh(other.body.data.refreshToken, 'second-device-001')).status).toBe(401);
  });

  it("cannot revoke another user's token", async () => {
    const a = await registerUser();
    const b = await registerUser();
    await api().post('/api/v1/auth/logout').set(auth(a)).send({ refreshToken: b.refreshToken });
    expect((await refresh(b.refreshToken, b.deviceId)).status).toBe(200);
  });
});

const wrongCode = (c) => String((Number(c) + 1) % 1_000_000).padStart(6, '0');

describe('email verification (6-digit code)', () => {
  it('verifies with the emailed code, once', async () => {
    const u = await registerUser();
    const code = codeFrom(lastEmailTo(u.email, 'verifyEmail'));
    expect(code).toMatch(/^\d{6}$/);
    expect((await api().post('/api/v1/auth/verify-email').set(auth(u)).send({ code })).status).toBe(204);
    expect((await api().get('/api/v1/me').set(auth(u))).body.data.user.emailVerified).toBe(true);
    const again = await api().post('/api/v1/auth/verify-email').set(auth(u)).send({ code });
    expect(again.body.error.code).toBe('ALREADY_VERIFIED');
  });

  it('requires sign-in and a well-formed code', async () => {
    const u = await registerUser();
    expect((await api().post('/api/v1/auth/verify-email').send({ code: '123456' })).status).toBe(401);
    expect((await api().post('/api/v1/auth/verify-email').set(auth(u)).send({ code: '12ab56' })).status).toBe(400);
  });

  it('locks the code after 5 wrong attempts', async () => {
    const u = await registerUser();
    const code = codeFrom(lastEmailTo(u.email, 'verifyEmail'));
    const remaining = [];
    for (let i = 0; i < 5; i += 1) {
      const res = await api().post('/api/v1/auth/verify-email').set(auth(u)).send({ code: wrongCode(code) });
      expect(res.body.error.code).toBe('INVALID_CODE');
      remaining.push(res.body.error.details.attemptsRemaining);
    }
    expect(remaining).toEqual([4, 3, 2, 1, 0]);
    // Even the right code no longer works.
    expect((await api().post('/api/v1/auth/verify-email').set(auth(u)).send({ code })).status).toBe(400);
  });

  it('resending invalidates the previous code', async () => {
    const u = await registerUser();
    const oldCode = codeFrom(lastEmailTo(u.email, 'verifyEmail'));
    expect((await api().post('/api/v1/auth/resend-verification').set(auth(u))).status).toBe(202);
    const newCode = codeFrom(lastEmailTo(u.email, 'verifyEmail'));
    if (newCode !== oldCode) expect((await api().post('/api/v1/auth/verify-email').set(auth(u)).send({ code: oldCode })).status).toBe(400);
    expect((await api().post('/api/v1/auth/verify-email').set(auth(u)).send({ code: newCode })).status).toBe(204);
    expect((await api().post('/api/v1/auth/resend-verification').set(auth(u))).body.error.code).toBe('ALREADY_VERIFIED');
  });
});

describe('password reset (6-digit code)', () => {
  const reset = (body) => api().post('/api/v1/auth/reset-password').send(body);

  it('always answers 202 and only emails real accounts', async () => {
    const ghost = uniqueEmail('ghost');
    expect((await api().post('/api/v1/auth/forgot-password').send({ email: ghost })).status).toBe(202);
    expect(lastEmailTo(ghost)).toBeUndefined();
    // Unknown email gets the same error as a wrong code.
    expect((await reset({ email: ghost, code: '123456', newPassword: 'brand-new-password-7' })).body.error.code).toBe('INVALID_CODE');
  });

  it('resets the password, signs out every device and the code works once', async () => {
    const u = await registerUser();
    await api().post('/api/v1/auth/forgot-password').send({ email: u.email });
    const code = codeFrom(lastEmailTo(u.email, 'passwordReset'));
    expect((await reset({ email: u.email, code, newPassword: 'brand-new-password-7' })).status).toBe(204);
    expect((await refresh(u.refreshToken, u.deviceId)).status).toBe(401);
    expect((await login(u.email, u.password, deviceId())).status).toBe(401);
    expect((await login(u.email, 'brand-new-password-7', deviceId())).status).toBe(200);
    expect((await reset({ email: u.email, code, newPassword: 'another-password-8' })).status).toBe(400);
  });

  it('rejects expired codes and locks after 5 wrong guesses', async () => {
    const u = await registerUser();
    await api().post('/api/v1/auth/forgot-password').send({ email: u.email });
    const code = codeFrom(lastEmailTo(u.email, 'passwordReset'));
    for (let i = 0; i < 5; i += 1) {
      // Different IPs so the per-minute limiter does not interfere: this tests the per-code lock.
      const res = await api().post('/api/v1/auth/reset-password').set('X-Forwarded-For', `10.8.0.${i}`).send({ email: u.email, code: wrongCode(code), newPassword: 'brand-new-password-7' });
      expect(res.body.error.code).toBe('INVALID_CODE');
    }
    // From a different IP (so the per-minute limiter is not what stops it): the code itself is now dead.
    const afterLock = await api().post('/api/v1/auth/reset-password').set('X-Forwarded-For', '10.9.9.9').send({ email: u.email, code, newPassword: 'brand-new-password-7' });
    expect(afterLock.status).toBe(400);
    expect(afterLock.body.error.code).toBe('INVALID_CODE');

    const v = await registerUser();
    await api().post('/api/v1/auth/forgot-password').send({ email: v.email });
    const code2 = codeFrom(lastEmailTo(v.email, 'passwordReset'));
    const user = await prisma.user.findUnique({ where: { email: v.email } });
    await prisma.authToken.updateMany({ where: { userId: user.id, type: 'PASSWORD_RESET' }, data: { expiresAt: new Date(Date.now() - 1) } });
    expect((await reset({ email: v.email, code: code2, newPassword: 'brand-new-password-7' })).status).toBe(400);
  });

  it('limits how many codes one email can request per hour', async () => {
    const u = await registerUser();
    const statuses = [];
    for (let i = 0; i < 6; i += 1) statuses.push((await api().post('/api/v1/auth/forgot-password').set('X-Forwarded-For', `10.0.0.${i}`).send({ email: u.email })).status);
    expect(statuses.slice(0, 5).every((s) => s === 202)).toBe(true);
    expect(statuses[5]).toBe(429);
  });
});

describe('profile', () => {
  it('updates profile fields', async () => {
    const u = await registerUser();
    const res = await api().patch('/api/v1/me').set(auth(u)).send({ fullName: 'Hana Tesfaye', phone: '+251 911 234 567', preferredLocale: 'am' });
    expect(res.status).toBe(200);
    expect(res.body.data).toMatchObject({ fullName: 'Hana Tesfaye', phone: '+251 911 234 567', preferredLocale: 'am' });
    expect((await api().patch('/api/v1/me').set(auth(u)).send({ email: 'x@y.z' })).status).toBe(400);
  });

  it('changes password, keeps this device and signs out others', async () => {
    const u = await registerUser();
    const other = await login(u.email, u.password, 'other-device-0001');
    const wrong = await api().post('/api/v1/me/change-password').set(auth(u)).send({ currentPassword: 'nope-nope-nope', newPassword: 'changed-password-1', deviceId: u.deviceId });
    expect(wrong.body.error.code).toBe('INVALID_PASSWORD');
    const res = await api().post('/api/v1/me/change-password').set(auth(u)).send({ currentPassword: u.password, newPassword: 'changed-password-1', deviceId: u.deviceId });
    expect(res.status).toBe(200);
    expect((await refresh(res.body.data.refreshToken, u.deviceId)).status).toBe(200);
    expect((await refresh(other.body.data.refreshToken, 'other-device-0001')).status).toBe(401);
  });

  it('registers devices with a unique order-number prefix', async () => {
    const u = await registerUser();
    const a = await api().post('/api/v1/me/devices').set(auth(u)).send({ deviceId: u.deviceId, appVersion: '0.1.0', fcmToken: 'fcm-token' });
    expect(a.status).toBe(200);
    expect(a.body.data.orderNumberPrefix).toMatch(/^[A-Z2-9]{4}$/);
    const again = await api().post('/api/v1/me/devices').set(auth(u)).send({ deviceId: u.deviceId, appVersion: '0.1.1' });
    expect(again.body.data.orderNumberPrefix).toBe(a.body.data.orderNumberPrefix);
    expect(again.body.data.appVersion).toBe('0.1.1');
  });

  it('account deletion signs out everywhere; signing in again cancels it', async () => {
    const u = await registerUser();
    expect((await api().delete('/api/v1/me').set(auth(u)).send({ password: 'wrong-wrong-wrong' })).status).toBe(400);
    const res = await api().delete('/api/v1/me').set(auth(u)).send({ password: u.password });
    expect(res.status).toBe(202);
    expect(res.body.data.status).toBe('PENDING_DELETION');
    expect((await api().get('/api/v1/me').set(auth(u))).status).toBe(401);
    expect((await refresh(u.refreshToken, u.deviceId)).status).toBe(401);
    const back = await login(u.email, u.password, deviceId());
    expect(back.status).toBe(200);
    expect(back.body.data.user.status).toBe('ACTIVE');
  });
});
