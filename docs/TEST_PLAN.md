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
| Email verification | 6-digit code (Phase 3): verify once while signed in, wrong code counts attempts, resend invalidates the old code, already-verified | 〃 |
| Password reset | No enumeration (202 + no email), code + email resets and signs out all devices, old password rejected, single use, expiry, **5 wrong attempts lock the code**, per-email hourly code limit | 〃 |
| Profile | Update, unknown field rejected, change password keeps this device & signs out others, device registration with unique order-number prefix, account deletion + cancellation by signing in | 〃 |
| Businesses | ETB/timezone/locale defaults for Ethiopia, seeded location/payment methods/Free plan, entitlements & usage, currency required for unknown countries, idempotent create by client id, one-business limit, **concurrent creation race**, role & permissions in response, optimistic concurrency, currency-change audit, invalid settings/timezone | `integration/businesses.test.js` |
| **Isolation (IDOR)** | Every business route returns 404 for non-members (read and write); a business's own path cannot reach another business's records; malformed ids → 404 | 〃 |
| Staff | Business-plan gate, invite → listed in the invitee's `GET /me/invitations` → accept (verified email required) → STAFF permissions, only invited email can accept, expiry, duplicate invite/member, seat limit incl. pending invites, idempotent invite replay | `integration/members.test.js` |
| Roles | Staff can't manage business/staff/audit/settings, manager can manage settings not staff, permission overrides (owner-only perms cannot be granted), owner immutable, removal revokes access immediately, re-invite after removal, audit log pagination & staff-activity gate | 〃 |
| Idempotency | Key required, replay returns identical body + `Idempotent-Replayed`, key reuse with different payload → 409, **8 concurrent duplicates → exactly one record**, failed attempts not recorded, keys scoped per business | `integration/idempotency.test.js` |
| Database safeguards | Stock ledger append-only (UPDATE/DELETE refused), quantity arithmetic CHECK, **an order item can be deducted only once**, SKU/barcode unique per business ignoring deleted rows, non-negative prices/reservations, payments positive, payment financial fields immutable & void-once, one owner per business, one current subscription | `integration/database.test.js` |
| Unit | Permissions, money rounding (half away from zero, no float drift), ids, stable JSON hashing, currency/timezone defaults, cursors | `unit/*.test.js` |

## 3. Phase 3 test cases (Android app)

| Area | Cases | File |
|---|---|---|
| ApiClient | Envelope unwrapping, bearer + device headers, error envelope → `ApiException` with field errors, offline → `NETWORK_ERROR`, 401 → refresh once → retry, **concurrent 401s share one refresh**, rejected refresh clears the session and reports expiry, refresh during an outage keeps the session, at most one retry, Idempotency-Key only when given | `mobile/test/core/api_client_test.dart` |
| Local database (Drift, in-memory SQLite) | Key-value JSON, business cache replacement, payment-method ordering/replacement, outbox idempotent by operation id, sign-out clears account data but keeps unsent operations and phone settings | `mobile/test/core/app_database_test.dart` |
| Validators & errors | Email, password (same 8-char rule as the server), confirm, name, 6-digit code, optional phone; server codes → translated messages; attempts left for `INVALID_CODE`; unknown codes never show raw server text | `mobile/test/core/validators_test.dart` |
| Translations | English and Amharic have the same keys, no empty strings, declared placeholders used in both | `mobile/test/core/l10n_parity_test.dart` |
| Navigation rules | Splash while loading; signed-out users only see account screens; no business → onboarding; signed in → cannot return to sign-in/onboarding | `mobile/test/core/redirect_test.dart` |
| Account flows (whole app, fake API) | Welcome → sign in: required-field validation sends nothing, wrong password message, success opens onboarding and stores the refresh token; register shows server field error and "email in use"; forgot → reset with code (attempts left shown) → back to sign in with confirmation; language switch to Amharic persists | `mobile/test/features/auth_flow_test.dart` |
| Onboarding & session (whole app, fake API) | Business creation **retried after a failure reuses the same id** (no duplicate business), chosen currency/country/type sent, dashboard shows greeting + verify banner + empty state with **no numbers**; offline start from cache with offline banner and session kept; revoked session → welcome; More → payment methods (incl. inactive) → sign out clears tokens and cache | `mobile/test/features/onboarding_and_session_test.dart` |
| Contract (real backend) | The app's own repositories against a running API: register (Amharic), create business with default payment methods, refresh, `/me`, invitations, wrong verification code, profile update, session restore via rotated token, change password, logout, old password rejected, login, logout-all | `mobile/test/contract/backend_contract_test.dart` (tag `contract`) |
| Visual check (manual) | Screens rendered at 360×800 dp with the bundled fonts in English and Amharic; found and fixed: invitation button overflow, theme forcing full-width buttons, onboarding keeping the previous step's scroll position, "→" missing from the fonts | — |

## 4. Execution summary

| Date | Phase | Command | Result |
|---|---|---|---|
| 2026-12-17 | 2 | `npm run lint` | 0 errors, 0 warnings |
| 2026-12-17 | 2 | `npm test` (PostgreSQL 16, Node 22) | **9 files, 89 tests passed, 0 failed** |
| 2026-12-17 | 2 | `npm audit --omit=dev` | 0 vulnerabilities |
| 2026-12-17 | 2 | Clean-checkout CI simulation (`npm ci` → lint → test → audit) | Passed |
| 2026-12-17 | 2 | Manual smoke: `npm run dev`, health, demo login, Swagger UI | Passed |
| 2026-12-17 | 3 | Backend `npm run lint` / `npm test` (after code-based verification and invitation list) | 0 problems / **9 files, 93 tests passed** |
| 2026-12-17 | 3 | `flutter analyze` (Flutter 3.50.3) | No issues |
| 2026-12-17 | 3 | `flutter test` | **37 passed, 1 skipped** (contract test needs a backend) |
| 2026-12-17 | 3 | `MARGINMATE_API_URL=… flutter test --tags contract` against the local API | **1 passed** (19 real requests, statuses as expected) |

## 5. Not yet covered (scheduled)

- SMTP delivery against a real provider (Phase 10; code path exists, console/memory transports tested).
- Load/performance tests (Phase 9).
- Building and running the APK on an emulator/phone: the Android SDK is not available in the development container used so far, so `flutter build apk` has not been run. Run section 10 of `docs/DEV_SETUP_WINDOWS.md` on your PC; mobile CI covers analyze + tests only.
- Secure-storage plugin behaviour on a real device (tests use an in-memory token store).
- Sync and finance-parity tests (Phases 6–8).
