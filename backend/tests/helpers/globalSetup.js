// Runs once before the whole suite: applies migrations to the TEST database.
import 'dotenv/config';
import { execFileSync } from 'node:child_process';

export default function setup() {
  const url = process.env.DATABASE_URL_TEST;
  if (!url) throw new Error('DATABASE_URL_TEST is not set (see backend/.env.example).');
  if (url === process.env.DATABASE_URL) throw new Error('DATABASE_URL_TEST must point to a different database than DATABASE_URL.');
  execFileSync('npx', ['prisma', 'migrate', 'deploy'], {
    env: { ...process.env, DATABASE_URL: url },
    stdio: ['ignore', 'ignore', 'inherit'],
    shell: process.platform === 'win32',
  });
}
