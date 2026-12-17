# MarginMate API (backend)

Node.js + Express 5 + Prisma 7 + PostgreSQL. JavaScript (ES modules). Design: [`docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md), endpoints: [`docs/API.md`](../docs/API.md).

## Prerequisites

Follow [`docs/DEV_SETUP_WINDOWS.md`](../docs/DEV_SETUP_WINDOWS.md) first: Git, Node.js LTS (22.12 or newer), PostgreSQL with the `marginmate` user and the `marginmate_dev` + `marginmate_test` databases.

## First-time setup (Windows PowerShell)

All commands run from the `backend` folder:

```powershell
cd C:\dev\marginmate\backend
```

1. **Install dependencies.** Downloads packages into `node_modules` and generates the Prisma client.
   ```powershell
   npm install
   ```
2. **Create your local configuration** from the template, then open it and replace the placeholders (database password, two random secrets — the file explains how to generate them).
   ```powershell
   Copy-Item .env.example .env
   notepad .env
   ```
3. **Create the database tables.** Applies every migration in `prisma/migrations` to `marginmate_dev`.
   ```powershell
   npx prisma migrate deploy
   ```
4. **Seed reference data** (plans, prices, system expense categories). Safe to run repeatedly.
   ```powershell
   npm run db:seed
   ```
   Optional demo account (development only):
   ```powershell
   $env:SEED_DEMO="true"; npm run db:seed; Remove-Item Env:SEED_DEMO
   ```
   Demo login: `demo@marginmate.local` / `demo-password-123`.

## Run

```powershell
npm run dev
```
Starts the API with auto-restart on file changes at `http://localhost:4000/api/v1`.

- Swagger UI: http://localhost:4000/api/docs
- Health: http://localhost:4000/api/v1/health
- Emails (verification, password reset, invitations) are printed in this terminal while `EMAIL_TRANSPORT=console`.

Try requests with VS Code's REST Client extension: open `tests/api/marginmate.http` and click **Send Request** above each block.

## Test

```powershell
npm test
```
Runs unit and integration tests against **`DATABASE_URL_TEST`** — that database is wiped on every run, so never point it at real data. Expected result: `Test Files 9 passed`, `Tests 89 passed`.

```powershell
npm run lint
```
Checks code style and bans unsafe money parsing (`parseFloat`).

## Useful commands

| Command | What it does |
|---|---|
| `npm run db:migrate` | After editing `prisma/schema.prisma`: creates and applies a new migration (development only; interactive). |
| `npx prisma migrate deploy` | Applies pending migrations (non-interactive; used in production). |
| `npm run db:reset` | **Deletes all dev data**, re-applies migrations and seeds. |
| `npx prisma studio` | Opens a browser UI to inspect the database. |

## Layout

```
src/
  app.js / server.js      Express app (imported by tests) / HTTP listener + graceful shutdown
  config/                 env validation, logger, permissions, plan catalogue
  db/                     Prisma client (pg driver adapter) + transaction helper
  middleware/             auth, business scope, permissions, validation, rate limits, errors
  routes/                 declarative routes (mount + OpenAPI in one place)
  controllers/            HTTP ↔ service translation
  services/               business logic (auth, businesses, staff, idempotency, audit, …)
  validators/             Zod request/response schemas
  utils/                  errors, money (decimal-safe), ids (UUID v7), crypto, pagination
prisma/
  schema.prisma           full MarginMate schema (all phases)
  migrations/             SQL migrations, incl. raw constraints & append-only triggers
  seed.js                 idempotent reference data
tests/
  unit/ integration/      Vitest + Supertest against a real PostgreSQL test DB
  api/marginmate.http     manual API collection
```

## Environment variables

See `.env.example` for every variable with an explanation. Required: `DATABASE_URL`, `DATABASE_URL_TEST` (tests), `JWT_ACCESS_SECRET`, `REFRESH_TOKEN_PEPPER`. The server refuses to start with missing or unsafe values (e.g. placeholder secrets or sandbox payments in production).
