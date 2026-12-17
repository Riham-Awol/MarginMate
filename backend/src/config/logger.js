import pino from 'pino';
import { env } from './env.js';

/** Paths never written to logs. */
const REDACT = [
  'req.headers.authorization',
  'req.headers.cookie',
  'req.headers["idempotency-key"]',
  '*.password',
  '*.newPassword',
  '*.currentPassword',
  '*.refreshToken',
  '*.accessToken',
  '*.token',
];

let transport;
if (env.NODE_ENV === 'development') {
  try {
    await import('pino-pretty');
    transport = { target: 'pino-pretty', options: { colorize: true, translateTime: 'SYS:HH:MM:ss' } };
  } catch {
    transport = undefined;
  }
}

export const logger = pino({ level: env.logLevel, redact: { paths: REDACT, censor: '[REDACTED]' }, transport });
