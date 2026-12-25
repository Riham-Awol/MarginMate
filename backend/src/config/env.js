// Loads and validates environment variables once at startup.
// The process refuses to start with missing or unsafe configuration.
import 'dotenv/config';
import { z } from 'zod';

const bool = (def) =>
  z
    .enum(['true', 'false', '1', '0'])
    .default(def ? 'true' : 'false')
    .transform((v) => v === 'true' || v === '1');

const int = (def) => z.coerce.number().int().positive().default(def);

const schema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: int(4000),
    LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).optional(),
    DATABASE_URL: z.string().url(),
    TRUST_PROXY: z.coerce.number().int().min(0).default(0),
    CORS_ORIGINS: z.string().default(''),

    JWT_ACCESS_SECRET: z.string().min(32, 'JWT_ACCESS_SECRET must be at least 32 characters'),
    JWT_ACCESS_TTL_SECONDS: int(900),
    JWT_ISSUER: z.string().default('marginmate-api'),
    JWT_AUDIENCE: z.string().default('marginmate-app'),
    REFRESH_TOKEN_PEPPER: z.string().min(32, 'REFRESH_TOKEN_PEPPER must be at least 32 characters'),
    REFRESH_TOKEN_TTL_DAYS: int(30),
    ARGON2_MEMORY_KIB: int(19456),
    ARGON2_TIME_COST: int(2),

    EMAIL_TRANSPORT: z.enum(['console', 'memory', 'smtp']).default('console'),
    EMAIL_FROM: z.string().default('MarginMate <no-reply@marginmate.local>'),
    SMTP_HOST: z.string().optional(),
    SMTP_PORT: z.coerce.number().int().positive().optional(),
    SMTP_SECURE: bool(false),
    SMTP_USER: z.string().optional(),
    SMTP_PASS: z.string().optional(),

    ENABLE_API_DOCS: z.enum(['true', 'false', '1', '0']).optional(),
    RATE_LIMIT_ENABLED: bool(true),
    RATE_LIMIT_LOGIN_PER_MINUTE: int(5),
    RATE_LIMIT_LOGIN_PER_HOUR_IP: int(30),
    RATE_LIMIT_REGISTER_PER_HOUR: int(10),
    RATE_LIMIT_CODES_PER_HOUR: int(5),
    RATE_LIMIT_API_PER_MINUTE: int(300),

    MAX_OWNED_BUSINESSES: int(1),
    MIN_SUPPORTED_APP_VERSION: z.string().regex(/^\d+\.\d+\.\d+$/).default('0.1.0'),
    PAYMENTS_SANDBOX_ENABLED: bool(false),

    STORAGE_DRIVER: z.enum(['local', 'database']).default('local'),
    STORAGE_LOCAL_DIR: z.string().default('./storage'),
    UPLOAD_MAX_BYTES: int(5 * 1024 * 1024),
  })
  .superRefine((env, ctx) => {
    if (env.EMAIL_TRANSPORT === 'smtp' && !env.SMTP_HOST) {
      ctx.addIssue({ code: 'custom', path: ['SMTP_HOST'], message: 'SMTP_HOST is required when EMAIL_TRANSPORT=smtp' });
    }
    if (env.NODE_ENV === 'production') {
      if (env.PAYMENTS_SANDBOX_ENABLED) {
        ctx.addIssue({ code: 'custom', path: ['PAYMENTS_SANDBOX_ENABLED'], message: 'Sandbox payments must never be enabled in production' });
      }
      if (env.STORAGE_DRIVER === 'local' && !process.env.STORAGE_LOCAL_DIR) {
        ctx.addIssue({ code: 'custom', path: ['STORAGE_LOCAL_DIR'], message: 'Set STORAGE_LOCAL_DIR to a persistent disk path in production' });
      }
      if (env.EMAIL_TRANSPORT === 'memory') {
        ctx.addIssue({ code: 'custom', path: ['EMAIL_TRANSPORT'], message: 'memory email transport is for tests only' });
      }
      if (/change-me|local-dev-only/i.test(env.JWT_ACCESS_SECRET + env.REFRESH_TOKEN_PEPPER)) {
        ctx.addIssue({ code: 'custom', path: ['JWT_ACCESS_SECRET'], message: 'Placeholder secrets are not allowed in production' });
      }
    }
  });

function load() {
  const source = { ...process.env };
  // Tests run against a dedicated database.
  if (source.NODE_ENV === 'test' && source.DATABASE_URL_TEST) source.DATABASE_URL = source.DATABASE_URL_TEST;
  const parsed = schema.safeParse(source);
  if (!parsed.success) {
    const lines = parsed.error.issues.map((i) => `  - ${i.path.join('.')}: ${i.message}`);
    console.error(`Invalid environment configuration:\n${lines.join('\n')}`);
    throw new Error('Invalid environment configuration');
  }
  const env = parsed.data;
  return Object.freeze({
    ...env,
    isProduction: env.NODE_ENV === 'production',
    isTest: env.NODE_ENV === 'test',
    apiDocsEnabled: env.ENABLE_API_DOCS ? ['true', '1'].includes(env.ENABLE_API_DOCS) : env.NODE_ENV !== 'production',
    corsOrigins: env.CORS_ORIGINS.split(',').map((s) => s.trim()).filter(Boolean),
    logLevel: env.LOG_LEVEL ?? (env.NODE_ENV === 'test' ? 'silent' : env.NODE_ENV === 'production' ? 'info' : 'debug'),
  });
}

export const env = load();
