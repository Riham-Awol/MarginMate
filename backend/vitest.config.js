import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    environment: 'node',
    globalSetup: ['./tests/helpers/globalSetup.js'],
    setupFiles: ['./tests/helpers/perFile.js'],
    // Integration tests share one PostgreSQL test database, so files run one at a time.
    fileParallelism: false,
    testTimeout: 20_000,
    hookTimeout: 60_000,
    env: {
      NODE_ENV: 'test',
      EMAIL_TRANSPORT: 'memory',
      LOG_LEVEL: process.env.TEST_LOG_LEVEL ?? 'silent',
      // Fast (still Argon2id) hashing in tests only.
      ARGON2_MEMORY_KIB: '1024',
      ARGON2_TIME_COST: '1',
      RATE_LIMIT_REGISTER_PER_HOUR: '100000',
      RATE_LIMIT_LOGIN_PER_HOUR_IP: '100000',
      RATE_LIMIT_API_PER_MINUTE: '100000',
      TRUST_PROXY: '1',
      STORAGE_LOCAL_DIR: './.test-storage',
    },
  },
});
