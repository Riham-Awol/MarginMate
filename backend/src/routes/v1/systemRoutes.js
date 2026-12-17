import { Router } from 'express';
import { z } from '../../openapi/registry.js';
import { prisma } from '../../db/prisma.js';
import { defineRoute } from '../define.js';
import { send } from '../../utils/respond.js';
import { SUPPORTED_CURRENCIES, SUPPORTED_LOCALES } from '../../utils/currency.js';
import { AppError } from '../../utils/errors.js';
import { env } from '../../config/env.js';

export const systemRouter = Router();
const tags = ['System'];

defineRoute(systemRouter, {
  tags, method: 'get', path: '/health', summary: 'Liveness probe', auth: false,
  response: { data: z.object({ status: z.literal('ok') }) },
  handler: (_req, res) => send(res, 200, { status: 'ok' }),
});

defineRoute(systemRouter, {
  tags, method: 'get', path: '/health/ready', summary: 'Readiness probe (checks the database)', auth: false,
  response: { data: z.object({ status: z.literal('ok'), database: z.literal('ok') }) }, errors: [503],
  handler: async (_req, res) => {
    try {
      await prisma.$queryRaw`SELECT 1`;
    } catch {
      throw new AppError(503, 'NOT_READY', 'Database unavailable.');
    }
    send(res, 200, { status: 'ok', database: 'ok' });
  },
});

defineRoute(systemRouter, {
  tags, method: 'get', path: '/meta/app-config', summary: 'Client configuration (supported currencies, locales, minimum app version)', auth: false,
  response: { data: z.object({ minSupportedAppVersion: z.string(), currencies: z.array(z.object({ code: z.string(), minorUnits: z.number(), symbol: z.string() })), locales: z.array(z.string()) }) },
  handler: (_req, res) =>
    send(res, 200, {
      minSupportedAppVersion: env.MIN_SUPPORTED_APP_VERSION,
      currencies: Object.entries(SUPPORTED_CURRENCIES).map(([code, c]) => ({ code, ...c })),
      locales: [...SUPPORTED_LOCALES],
    }),
});
