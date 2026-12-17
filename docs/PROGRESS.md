# MarginMate — Progress Log

## Phase status

| Phase | Status |
|---|---|
| 1. Product foundation & architecture | ✅ Complete (open decisions accepted 2026-12-17) |
| 2. Backend & database | ✅ Complete — awaiting your confirmation to start Phase 3 |
| 3. Flutter foundation & auth | ⏳ Next |
| 4–10 | ⏳ Not started |

## Phase 1 checkpoint (2026-12-17)

**Delivered (documentation only — no application code yet):**
- `docs/PRD.md` — vision, personas, MVP vs future scope, functional & non-functional requirements, success metrics.
- `docs/ARCHITECTURE.md` — system diagram, stack decisions, backend & mobile layering, security architecture, offline sync design, finance parity strategy, folder structure.
- `docs/DATABASE.md` — conventions, ER diagram, all tables, relationships, integrity safeguards, migration/seed strategy.
- `docs/API.md` — conventions, error model, pagination, rate limits, roles/permissions, full endpoint catalogue, order state machine.
- `docs/FINANCIAL_RULES.md` — money representation, rounding, definitions, recognition, COGS, returns, balances, worked example, edge cases.
- `docs/SUBSCRIPTIONS.md` — plans, entitlements, lifecycle, payment compliance research plan, adapter interface.
- `docs/UX_DESIGN.md` — design tokens, components, screen map, key flows, screen-state checklist.
- `docs/ROADMAP.md`, `docs/RISKS.md`, `docs/DEV_SETUP_WINDOWS.md`.
- Root `README.md`, `.gitignore`.

**Database changes:** none applied (design only). **Tests executed:** none (no code yet).

## Decisions

OPEN-1 … OPEN-5 and OPEN-7 were **accepted as recommended** on 2026-12-17. OPEN-6 (production email provider) stays open until Phase 10.

### Original decision table

| ID | Question | Recommendation |
|---|---|---|
| OPEN-1 | Should Free accounts sync to the cloud (single device), or be local-only? | Free syncs (one device); Pro = multi-device + full history + exports. See ARCHITECTURE §2. |
| OPEN-2 | Costing method: moving weighted average (recommended) vs FIFO? | Weighted average — simpler, offline-friendly; FIFO can come later if users ask. |
| OPEN-3 | Revenue recognition for orders at **Shipped** (or Delivered if Shipped skipped)? | Yes. Alternative: Delivered only (simpler for cash-on-delivery sellers but stock and revenue diverge while in transit). |
| OPEN-4 | Quantities integer-only in MVP? | Yes; fractional quantities v1.2. |
| OPEN-5 | 14-day Pro trial? | Yes, once per business — but only meaningful once a compliant payment path exists. |
| OPEN-6 | Email provider for verification/reset in production | Decide in Phase 10; dev uses console transport. |
| OPEN-7 | Will you launch paid plans at v1.0, or Free-only first while payment research completes? | Free-only internal/closed testing; switch on paid plans once compliant (SUBSCRIPTIONS §5.3). |

## Phase 2 checkpoint (2026-12-17)

**Implemented (backend, `backend/`):**
- Express 5 app: env validation (refuses unsafe production config), structured logging with secret redaction, request IDs, Helmet, CORS allow-list, JSON size limit, centralized errors with stable codes, graceful shutdown.
- Prisma 7 schema for **all 40 tables** of the design + 3 migrations (tables; constraints/partial uniques/append-only triggers; device prefix). Idempotent seed (plans, ETB/USD prices, system expense categories) + optional demo account.
- Auth: register, login, refresh with rotation + reuse detection + device binding, logout, logout-all, email verification, resend, forgot/reset password, change password, profile, device registration, account-deletion request (sign-in during grace cancels). Argon2id, HMAC-hashed refresh/one-time tokens, constant-shape login errors, rate limits.
- Businesses: onboarding create (default location, payment methods incl. telebirr/CBE Birr for ET, Free subscription), list, get with role/permissions, update with optimistic concurrency, currency-change audit, ownership limit (race-safe).
- Staff: invite (Business plan + seat limit, race-safe), accept (email-bound, expiring), role/permission overrides, remove/cancel, re-join.
- Authorization: business-scope middleware (404 for non-members), role permissions with overrides, plan feature gates, server-side entitlements + usage.
- Idempotency service: exactly-once writes with the record committed in the same transaction (used by invites and payment methods now; sales/payments/stock in Phases 4–5).
- Payment methods CRUD, audit log listing with cursor pagination, change log for future sync.
- Swagger UI at `/api/docs` generated from the same validators; REST Client collection; GitHub Actions CI.

**Database changes:** migrations `20261217113427_init`, `20261217113500_constraints`, `20261217120000_device_prefix_unique`.

**Tests:** 9 files, **89 passed / 0 failed**; lint clean; `npm audit` 0 vulnerabilities; clean-checkout CI simulation passed. Details: `docs/TEST_PLAN.md`.

**Known issues / limitations:**
- `prisma` 7.10 CLI pulled a vulnerable transitive dev dependency (`effect` < 3.22, ReDoS); fixed with an npm `overrides` entry. Re-check when upgrading Prisma.
- SMTP email transport is implemented but not tested against a real provider (Phase 10, OPEN-6).
- Email links point to `APP_LINK_BASE_URL`; the app-side deep-link handling arrives in Phase 3.
- Rate limits use in-memory counters (correct for one server instance; a shared store is needed only if we scale to several instances).
- The account-deletion purge job (removing data after the grace period) is scheduled for Phase 10 with the other scheduled jobs; the request/cancel flow works now.
- Amharic email copy needs native-speaker review (RISKS D4).

## Deferred deliverables (scheduled for later phases)
`docs/TEST_PLAN.md` (started; completed in Phase 9), `docs/DEPLOYMENT.md` (Phase 10), `docs/PLAY_STORE_LAUNCH.md` (Phase 10), `docs/PAYMENTS_RESEARCH.md` (before Phase 8), `docs/SECURITY_CHECKLIST.md` (Phase 9).

