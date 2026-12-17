# MarginMate — Test Plan

Living document: each phase adds its test cases and execution summary. Full QA deliverables (E2E suite, security checklist, release checklist, bug template) are completed in Phase 9.

## 1. Strategy

| Level | Tooling | Scope |
|---|---|---|
| Backend unit | Vitest | Pure functions: permissions, money/rounding, ids, crypto, currency, pagination, later finance formulas. |
| Backend integration | Vitest + Supertest + **real PostgreSQL** (`DATABASE_URL_TEST`) | Every endpoint through the full middleware chain; database constraints and triggers; concurrency. No mocked database — locking, unique constraints and transactions are what we're testing. |
| Database safeguards | Vitest + Prisma | Append-only ledgers, CHECKs, partial unique indexes behave even if application code is wrong. |
| API (manual) | `backend/tests/api/marginmate.http` (VS Code REST Client) + Swagger UI | Exploratory checks. |
| Mobile (Phase 3+) | flutter_test, Drift in-memory, integration_test | Widgets, forms, navigation, local DB, sync. |
| Finance parity (Phase 6) | Shared JSON vectors run by both suites | Server and device compute identical numbers. |
| E2E (Phase 9) | Scripted API scenarios + device runs | The 20 critical scenarios from the brief. |

Each test file starts from an empty, freshly seeded test database. Files run sequentially; tests inside a file use unique users/businesses.

## 2. Phase 2 test cases (backend foundation)

| Area | Cases | File |
|---|---|---|
| System | Liveness/readiness, app config, structured 404, request-id echo & sanitising, no `X-Powered-By`, malformed JSON → 400, OpenAPI document covers routes, plan catalogue prices (ETB/USD) | `integration/system.test.js` |
| Registration | Account + session created, Argon2id hash stored, refresh token stored hashed, no secrets in responses, Amharic verification email, duplicate email (case-insensitive) → 409, validation incl. unknown fields | `integration/auth.test.js` |
| Login | Success, identical error for wrong password vs unknown email, rate limit after 5 attempts → 429, disabled account → 403 | 〃 |
| Access tokens | Protected routes need a token, forged signature rejected, disabled user's token stops working | 〃 |
| Refresh rotation | Rotation, **reuse detection revokes the whole family**, device binding, concurrent refresh → exactly one succeeds, expiry | 〃 |
| Logout | Current device, all devices, cannot revoke another user's token | 〃 |
| Email verification | Verify once, resend invalidates old link, already-verified | 〃 |
| Password reset | No enumeration (202 + no email), reset signs out all devices, old password rejected, single use, expiry | 〃 |
| Profile | Update, unknown field rejected, change password keeps this device & signs out others, device registration with unique order-number prefix, account deletion + cancellation by signing in | 〃 |
| Businesses | ETB/timezone/locale defaults for Ethiopia, seeded location/payment methods/Free plan, entitlements & usage, currency required for unknown countries, idempotent create by client id, one-business limit, **concurrent creation race**, role & permissions in response, optimistic concurrency, currency-change audit, invalid settings/timezone | `integration/businesses.test.js` |
| **Isolation (IDOR)** | Every business route returns 404 for non-members (read and write); a business's own path cannot reach another business's records; malformed ids → 404 | 〃 |
| Staff | Business-plan gate, invite → accept → STAFF permissions, only invited email can accept, expiry, duplicate invite/member, seat limit incl. pending invites, idempotent invite replay | `integration/members.test.js` |
| Roles | Staff can't manage business/staff/audit/settings, manager can manage settings not staff, permission overrides (owner-only perms cannot be granted), owner immutable, removal revokes access immediately, re-invite after removal, audit log pagination & staff-activity gate | 〃 |
| Idempotency | Key required, replay returns identical body + `Idempotent-Replayed`, key reuse with different payload → 409, **8 concurrent duplicates → exactly one record**, failed attempts not recorded, keys scoped per business | `integration/idempotency.test.js` |
| Database safeguards | Stock ledger append-only (UPDATE/DELETE refused), quantity arithmetic CHECK, **an order item can be deducted only once**, SKU/barcode unique per business ignoring deleted rows, non-negative prices/reservations, payments positive, payment financial fields immutable & void-once, one owner per business, one current subscription | `integration/database.test.js` |
| Unit | Permissions, money rounding (half away from zero, no float drift), ids, stable JSON hashing, currency/timezone defaults, cursors | `unit/*.test.js` |

## 3. Execution summary

| Date | Phase | Command | Result |
|---|---|---|---|
| 2026-12-17 | 2 | `npm run lint` | 0 errors, 0 warnings |
| 2026-12-17 | 2 | `npm test` (PostgreSQL 16, Node 22) | **9 files, 89 tests passed, 0 failed** |
| 2026-12-17 | 2 | `npm audit --omit=dev` | 0 vulnerabilities |
| 2026-12-17 | 2 | Clean-checkout CI simulation (`npm ci` → lint → test → audit) | Passed |
| 2026-12-17 | 2 | Manual smoke: `npm run dev`, health, demo login, Swagger UI | Passed |

## 4. Not yet covered (scheduled)

- SMTP delivery against a real provider (Phase 10; code path exists, console/memory transports tested).
- Load/performance tests (Phase 9).
- Mobile, sync and finance-parity tests (Phases 3, 6, 7).
