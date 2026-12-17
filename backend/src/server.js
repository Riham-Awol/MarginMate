import { createApp } from './app.js';
import { env } from './config/env.js';
import { logger } from './config/logger.js';
import { prisma } from './db/prisma.js';

const app = createApp();
const server = app.listen(env.PORT, () => {
  logger.info(`MarginMate API listening on http://localhost:${env.PORT}/api/v1 (${env.NODE_ENV})`);
  if (env.apiDocsEnabled) logger.info(`API docs: http://localhost:${env.PORT}/api/docs`);
});

// Graceful shutdown: stop accepting connections, finish in-flight requests, close the DB pool.
let shuttingDown = false;
async function shutdown(signal) {
  if (shuttingDown) return;
  shuttingDown = true;
  logger.info({ signal }, 'Shutting down');
  const force = setTimeout(() => process.exit(1), 10_000);
  force.unref();
  server.close(async () => {
    await prisma.$disconnect();
    process.exit(0);
  });
}
process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
process.on('unhandledRejection', (err) => logger.error({ err }, 'Unhandled promise rejection'));
