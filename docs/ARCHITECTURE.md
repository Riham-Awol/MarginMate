# MarginMate — System Architecture

## 1. Overview

```mermaid
flowchart TB
    subgraph Device["Android device (Flutter app)"]
        UI["UI (screens & widgets)"] --> CTRL["Riverpod controllers"]
        CTRL --> REPO["Repositories"]
        REPO --> LDB[("Drift / SQLite<br/>local data + read models")]
        REPO --> OUTBOX[("Operation outbox<br/>(pending ops)")]
        SYNC["Sync engine"] --> OUTBOX
        SYNC --> LDB
        SYNC --> API_CLIENT["Dio API client<br/>(auth interceptor)"]
        CONN["Connectivity monitor"] --> SYNC
        SEC["Secure storage<br/>(refresh token)"] --> API_CLIENT
        FIN_C["Finance engine (Dart)<br/>provisional figures"] --> LDB
    end

    API_CLIENT -- "HTTPS /api/v1" --> GW

    subgraph Backend["Node.js / Express (Render)"]
        GW["Middleware: helmet, CORS, rate limit,<br/>auth, business scope, validation"] --> ROUTES["Routes → Controllers"]
        ROUTES --> SVC["Domain services<br/>(inventory, orders, payments, returns,<br/>expenses, finance, entitlements, sync)"]
        SVC --> PRISMA["Prisma repositories"]
        SVC --> PAY["Payment adapter interface<br/>(Sandbox | Play Billing | Chapa | …)"]
        SVC --> STORE["Storage adapter<br/>(Supabase Storage / S3)"]
        SVC --> NOTIF["Notification service<br/>(FCM + in-app)"]
        SVC --> MAIL["Email adapter<br/>(console in dev | SMTP/API in prod)"]
        JOBS["Scheduled jobs<br/>(alerts, renewals, cleanup)"] --> SVC
    end

    PRISMA --> PG[("PostgreSQL")]
    STORE --> OBJ[("Object storage")]
    NOTIF --> FCM["Firebase Cloud Messaging"]
    PAY --> PSP["Payment provider(s)"]
    PSP -- "signed webhooks" --> GW
```

**Source of truth.** PostgreSQL is authoritative for all business data, entitlements and final financial figures. The device holds a synchronized copy plus pending operations so it can work offline; figures computed on the device are labelled *provisional* until synced (in practice they match — see §7).

## 2. Technology stack and decisions

The requested stack is kept. The points below are clarifications or small changes, each with a reason.

| Area | Choice | Notes / reason |
|---|---|---|
| Mobile | Flutter (stable), Dart 3, Material 3 | As requested. |
| State | Riverpod 2/3 with code generation (`riverpod_generator`) | Less boilerplate, compile-time safety. |
| Navigation | GoRouter with `StatefulShellRoute` | Keeps each bottom tab's stack alive. Redirect guards for auth/onboarding. |
| HTTP | Dio + interceptors | Auth refresh with single-flight lock, retry with backoff, gzip. |
| Local DB | Drift + `sqlite3_flutter_libs` | Typed queries, migrations, reactive streams for UI. |
| Secrets on device | `flutter_secure_storage` | Refresh token, device ID. Access token kept in memory only. |
| Connectivity | `connectivity_plus` **plus** a real reachability check (`GET /health`) | `connectivity_plus` only reports the radio state, not real internet access. |
| Notifications | `firebase_messaging` + `flutter_local_notifications` | Local notifications also used for offline-computed alerts (low stock). |
| PDF | `pdf` + `printing` + `share_plus` | Receipts, reports. Noto Sans Ethiopic embedded for Amharic. |
| Images | `image_picker` + `flutter_image_compress` | Compress to ≤ 1280 px / ~300 KB before upload. |
| Barcode | `mobile_scanner` | CameraX/ML Kit-based; runs offline. |
| Money (Dart) | **Integer minor units (`int`)** in a `Money` value type; `decimal` package only for display/parsing | Avoids floating point; ints are fast and SQLite-friendly. ETB has 2 decimal places (santim). |
| Localization | `flutter_localizations` + `intl` + ARB (`gen-l10n`) | English and Amharic first; adding a language = adding an ARB file. |
| Backend runtime | Node.js LTS (≥ 22.12), Express 5, **JavaScript ES modules** | As requested; JSDoc types for editor help without a TS build. Express 5 forwards async errors to the error handler automatically. |
| ORM | Prisma 7 (PostgreSQL) with `@prisma/adapter-pg` | Migrations, typed client. Prisma 7 moves the DB URL to `prisma.config.js` and runs queries through a driver adapter. `Decimal` columns are `Prisma.Decimal` (decimal.js). |
| Validation | Zod 4 | Each route is declared once (`src/routes/define.js`): the same definition mounts the middleware chain and registers OpenAPI (`@asteasolutions/zod-to-openapi`), so docs cannot drift from validation. |
| Money (Node) | `decimal.js` (via `Prisma.Decimal`); API transmits money as **strings** (`"1250.00"`) | JSON numbers are floats; strings are exact. |
| Auth | Argon2id (`argon2`) for passwords; JWT (HS256) access tokens, 15 min; opaque random refresh tokens stored **hashed** in DB, rotated on use with reuse detection | Opaque refresh tokens can be revoked server-side; JWT refresh tokens cannot without a denylist. Trade-off: after sign-out or "sign out everywhere", an already-issued access token keeps working until it expires (≤ 15 min); disabled accounts are rejected immediately because every request reloads the user. |
| API docs | Swagger UI at `/api/docs` (disabled or protected in production) | |
| Logging | `pino` + `pino-http`, request IDs, PII redaction | Structured logs for Render. |
| Error monitoring | Sentry free tier (backend + Flutter) — optional | Add only when DSN provided; no-op otherwise. |
| Testing | Backend: **Vitest** + Supertest against a real test Postgres (Vitest chosen over Jest: native ES-module support). Mobile: `flutter_test`, `mocktail`, Drift in-memory DB, `integration_test`. | Real DB in tests — financial and locking behaviour cannot be trusted to mocks. |
| Email | Adapter: `console` (dev), SMTP or transactional API (prod: e.g. Brevo/Resend free tiers — choose and verify at Phase 2) | Needed for verification and password reset. |
| Hosting | Render web service (backend) | **Caution:** Render's free web services sleep when idle (slow first request) and free Postgres instances have historically expired after a fixed period. Verify current terms in Phase 10; plan for the cheapest paid instance or a separate managed Postgres (Supabase/Neon) for production. |
| Database | Managed PostgreSQL 15+ | |
| Storage | Supabase Storage (S3-compatible) behind a storage adapter | Private bucket; signed URLs; swappable to any S3. |
| CI | GitHub Actions: lint + tests for backend (with Postgres service) and Flutter | |

**Proposed change requiring your confirmation (affects product, not just tech):** the brief puts *cloud backup and synchronization* only in Pro, with Free being "local offline". I recommend that **Free accounts also sync to the server** (one device), and that Pro adds **multi-device sync, full history and backup/export**. Reasons:

1. Server-side entitlement enforcement, server financial calculations and business-level security all require data on the server. A local-only tier needs a second, unverifiable code path for every calculation.
2. A free user who loses their phone loses their business records — that destroys trust and word-of-mouth in the launch market.
3. Storage cost per small business is tiny (kilobytes of rows; images are capped).

If you prefer local-only Free, the architecture still works (the outbox simply never uploads), but Free limits become client-enforced only. Decision recorded as **OPEN-1** in PROGRESS.md.

## 3. Backend architecture

### 3.1 Layers

| Layer | Responsibility | Must not |
|---|---|---|
| `routes/` | Map URL + method → middleware chain → controller. | Contain logic. |
| `middleware/` | `requestId`, `auth` (verify JWT), `businessScope` (load membership for `:businessId`, attach `req.ctx = {userId, businessId, role, permissions, entitlements}`), `requirePermission('orders.write')`, `requireEntitlement('reports.export')`, `validate(schema)`, `idempotency`, `rateLimit`, `errorHandler`. | Touch business tables beyond membership/entitlement loading. |
| `controllers/` | Translate HTTP ↔ service calls, shape responses. | Run queries directly. |
| `services/` | Domain logic, invariants, DB transactions, audit logging, emitting change-log entries. | Know about `req`/`res`. |
| `repositories/` | Reusable Prisma queries that always take `businessId` as the first argument. | Be called without a business scope. |
| `validators/` | Zod schemas per endpoint (body, query, params). | |
| `utils/` | `money.js` (decimal helpers & rounding), `errors.js` (`AppError` subclasses), `pagination.js`, `phone.js`, `dates.js` (business timezone ranges). | |

### 3.2 Domain services

- `authService` — register, login, refresh rotation, logout, password reset, email verification.
- `businessService`, `memberService` — business profile, staff invitation & roles.
- `catalogService` — products, variants, categories, suppliers.
- `inventoryService` — **the only code allowed to change stock levels**. Exposes `applyMovement(tx, {...})`, `reserve`, `release`, `consumeReservation`. Uses `SELECT … FOR UPDATE` on `stock_levels` rows inside the caller's transaction.
- `orderService` — create sale/order, edit, status transitions (state machine in `orderStateMachine.js`), cancellation.
- `paymentService` — payments, refunds, allocations, derived payment status.
- `returnService` — returns, inspection (restock/damaged), reversals.
- `expenseService` — expenses, recurring rules, audit.
- `financeService` — **single implementation of every financial formula** used by dashboard, analytics, reports and exports.
- `reportService` — PDF/CSV generation on top of `financeService`.
- `entitlementService` — computes the effective plan and limits for a business; used by middleware and by services that check counts (e.g. product limit).
- `subscriptionService` + `payments/adapters/*` — plans, checkout, webhook processing, renewal, grace periods.
- `syncService` — push (apply operation batch idempotently), pull (change feed), conflicts.
- `notificationService` — in-app records, FCM dispatch, de-duplication, preferences.
- `auditService` — append-only audit log.
- `storageService` — signed upload/download URLs, MIME/size validation.

### 3.3 Transaction and concurrency rules

- Every multi-step financial or inventory operation runs inside one `prisma.$transaction` (interactive, `ReadCommitted` + row locks; `Serializable` is not needed because stock rows are locked explicitly).
- Stock rows are locked in a **deterministic order (by variant id)** to prevent deadlocks when an order has several items.
- Mutating "editable" entities (products, customers, suppliers, expenses, orders before fulfilment) use **optimistic concurrency**: each row has `version`; updates include `WHERE version = :expected`; mismatch → `409 VERSION_CONFLICT`.
- Ledger tables (`stock_movements`, `payments`, `audit_logs`, `subscription_events`) are **append-only**. Corrections are new reversing records.

### 3.4 Response format

```json
{ "data": { ... }, "meta": { "requestId": "…", "nextCursor": "…" } }
```
```json
{ "error": { "code": "INSUFFICIENT_STOCK", "message": "Only 2 left of Red Dress (M).", "details": [ ... ], "requestId": "…" } }
```

Details in API.md.

## 4. Mobile architecture

Feature-first structure with three layers per feature:

```
features/<feature>/
  data/          # DTOs, Drift DAOs, remote data source, repository implementation
  domain/        # entities (immutable, freezed), value objects, use-case functions
  presentation/  # screens, widgets, Riverpod controllers (AsyncNotifier)
```

Key rules:

- **UI reads only from the local database** (Drift streams). The network never feeds the UI directly; it feeds the local DB via the sync engine. This gives one code path for online and offline.
- **Writes go through repositories**, which in **one local SQLite transaction**: (1) apply the change to local tables optimistically, (2) append an operation to the outbox. Then the sync engine is nudged.
- Reads that are only available online (e.g. full-history analytics older than the local window, subscription checkout) are clearly marked and show an offline state.
- `core/` contains: `money/` (Money type, formatting per currency/locale), `finance/` (Dart finance engine mirroring backend formulas), `db/` (Drift database, migrations), `network/` (Dio, interceptors, API error mapping), `sync/` (engine, outbox, conflict store), `auth/` (session, token storage), `l10n/`, `theme/`, `routing/`, `widgets/` (shared components).

## 5. Security architecture

| Threat | Control |
|---|---|
| Credential stuffing / brute force | Rate limit login & reset per IP and per email; Argon2id; generic error messages. |
| Stolen refresh token | Opaque token hashed (SHA-256) in DB, bound to device ID, rotated on each use; reuse of a rotated token revokes the whole token family. |
| IDOR / cross-business access | All business routes are `/businesses/:businessId/...`; `businessScope` middleware verifies active membership; repositories require `businessId` in every `where`; child lookups use composite conditions (`{ id, businessId }`). Automated tests attempt cross-business access on every resource. |
| Privilege escalation inside a business | Role + permission checks per route; Staff cannot read cost/profit fields (response serializers strip them). |
| Injection | Prisma parameterized queries; raw SQL only via tagged `Prisma.sql`; Zod validation with strict schemas (unknown keys rejected). |
| Malicious uploads | Signed upload URLs scoped to business + purpose; MIME allow-list (JPEG/PNG/WebP/PDF), magic-byte check on finalize, size ≤ 5 MB, images re-encoded on device. Private bucket; downloads via short-lived signed URLs. |
| Forged payment webhooks | Signature verification per provider (HMAC/JWS), timestamp tolerance, idempotent processing by provider event ID, then **re-query the provider API** before granting entitlement. |
| Client-side subscription tampering | Entitlements computed server-side on every protected request; client cache is advisory. |
| Secrets leakage | `.env` never committed; `.env.example` only; Render env vars; GitHub secret scanning enabled; logs redact `authorization`, `password`, `token`. |
| Transport | HTTPS only in production (Render TLS); HSTS; Android `network_security_config` disallows cleartext except `10.0.2.2` in debug. |
| Sensitive actions | Audit log for: login, password change, staff changes, deletions, expense edits, stock adjustments, refunds, subscription changes, data export, account deletion. |
| Lost device | Remote logout (revoke all sessions); local DB is in app-private storage. Optional app PIN/biometric lock (v1.1). SQLCipher encryption considered for v1.1 (size/perf trade-off on low-end devices). |

## 6. Offline-first synchronization

### 6.1 Principles

1. **Client-generated UUIDs** (v7, time-ordered) for every entity created on the device, so records never need ID remapping after sync.
2. **Operations, not row diffs.** The device sends *intents* (`order.create`, `payment.record`, `stock.adjust`, `expense.update`…), each with:
   - `opId` (UUID v7) — idempotency key, unique per business;
   - `type`, `payload`, `occurredAt` (device time), `deviceId`, `baseVersion` for updates of editable entities.
   The server re-validates and re-executes each intent with the same domain services used by online requests. Server-computed values (COGS snapshot, balances, stock after) replace the device's provisional values on pull.
3. **Online writes use the same path.** A normal online request carries `Idempotency-Key: <opId>`; it is recorded in the same `sync_operations` table. Retrying a timed-out request is always safe.
4. **Append-only ledgers merge naturally.** Two offline devices selling the same product both produce stock movements; the server applies both; the resulting stock is correct by construction. Only **editable reference data** can truly conflict.

### 6.2 Device side

```
outbox(op_id PK, seq, business_id, type, payload_json, status[pending|in_flight|failed|conflict|done],
       attempts, last_error, created_at, depends_on_op_id)
```

- Operations are sent **in `seq` order per business**, in batches of ≤ 50, gzip-compressed.
- Dependencies are implicit in order (create customer before order referencing it). If an op is rejected, later ops that reference its entity are held (`blocked`) rather than sent.
- Triggers: app start, connectivity regained + `/health` reachable, after each local write (debounced 2 s), periodic (every 15 min in foreground; `workmanager` background task opportunistically).
- Backoff: exponential with jitter (2 s → 5 min cap). Permanent errors (validation, forbidden) go to `failed` immediately and are shown to the user with "Retry / Edit / Discard".
- **Pull**: `GET /sync/changes?cursor=<lastSeq>` returns changed entities since the cursor (per business), paginated. Applied to local tables in one transaction; cursor saved only after commit.
- Pending local ops win for display: a pulled row is not shown over a locally modified row with pending ops until those ops are acknowledged (prevents flicker/revert).

### 6.3 Server side

```
POST /api/v1/businesses/:businessId/sync/push   { deviceId, operations: [...] }
→ { results: [ { opId, status: "applied" | "duplicate" | "rejected" | "conflict", entity?, error?, conflictId? } ], serverCursor }
```

For each operation, inside its own DB transaction:

1. `INSERT INTO sync_operations (business_id, op_id, …) ON CONFLICT DO NOTHING`. If the row already exists → return the **stored result** (`duplicate`) — no re-execution. If the existing row has a different payload hash → `rejected: IDEMPOTENCY_KEY_REUSED`.
2. Authorize (membership, permission, entitlement) **as of now** — a removed staff member's queued ops are rejected.
3. Execute the domain service. Store the result JSON in `sync_operations`.
4. Every change writes a row to `change_log (seq bigserial, business_id, entity_type, entity_id)` in the same transaction, which feeds pull.

### 6.4 Conflict policy

| Situation | Policy |
|---|---|
| Duplicate submission of same op | Returned as `duplicate` with original result. Never applied twice. |
| Offline sale but stock is now insufficient (another device sold it) | **Accept** (the goods physically left), allowing stock to go negative for that variant, and create a `NEGATIVE_STOCK` conflict for the owner to reconcile (adjust stock or return). Rejecting a completed real-world sale would corrupt the books. Online sales are still blocked when stock is insufficient. |
| Update to product/customer/supplier/expense with stale `baseVersion` | Field-level merge: if the changed fields don't overlap with server-side changes since `baseVersion`, apply. If they overlap → `conflict` record with both values; user picks "Keep mine / Keep server". Nothing silently overwritten. |
| Order status change that is no longer valid (e.g. order cancelled on another device) | `rejected: INVALID_TRANSITION`; device shows server state and the rejected action. |
| Update or payment for an entity deleted/archived on server | Payments/sales against archived products are accepted (history must be preserved); edits to deleted items → conflict. |
| Clock skew | Server stores both `occurredAt` (device, used for business date if within ±48 h of receipt, else flagged) and `receivedAt`. |
| Entitlement exceeded while offline (e.g. 31st product on Free) | Accept creation of records that represent real transactions (sales, payments, expenses); reject plan-limited creations (products beyond limit) with a clear upgrade/archive message. Limits are also checked locally against cached entitlements to prevent this in most cases. |

### 6.5 Sync status UI

- App bar chip: **Online · Synced** (green), **Offline** (grey, "12 changes saved on this phone"), **Syncing…** (animated), **Sync failed** (red, tap → list with Retry).
- Settings → Sync: last successful sync time, pending/failed/conflict lists, "Sync now", export local diagnostics.

### 6.6 Local data window

The device keeps all reference data (products, customers, suppliers, categories) and transactions for the last **13 months** (configurable). Older history and full-period analytics are fetched on demand when online. Free plan history visibility (30 days) is applied in queries, not by deleting data.

## 7. Finance engine parity (server ↔ device)

- Backend `financeService` is authoritative.
- The Dart `finance` package implements the same formulas over local data for instant offline dashboards.
- A shared folder `shared/test-vectors/finance/*.json` contains input datasets and expected outputs (written by hand and cross-checked in a spreadsheet). **Both** the Jest and Flutter test suites run against every vector; CI fails if either diverges.
- After sync, dashboard numbers are re-computed from server-confirmed values (COGS snapshots come from the server).

## 8. Notifications

- Server jobs (cron via `node-cron` in the web process on small scale, or Render Cron Job) evaluate: low stock (on movement, event-driven), overdue orders (daily), unpaid balances (weekly), slow movers (weekly), recurring expenses (daily), subscription expiry (daily).
- Each notification has a `dedupe_key` (e.g. `low_stock:<variantId>:<date>`) to avoid spam.
- Device also raises low-stock local notifications offline after local sales.

## 9. Recommended project folder structure

```
marginmate/
├── .github/
│   └── workflows/
│       ├── backend-ci.yml
│       └── mobile-ci.yml
├── backend/
│   ├── prisma/
│   │   ├── schema.prisma
│   │   ├── migrations/
│   │   └── seed.js                 # plans, system expense categories, dev demo data (dev only)
│   ├── src/
│   │   ├── config/                 # env.js (zod-validated env), logger.js, swagger.js
│   │   ├── db/                     # prisma client singleton, transaction helpers
│   │   ├── middleware/             # auth, businessScope, permissions, entitlement, validate, idempotency, rateLimit, errorHandler
│   │   ├── routes/                 # v1/index.js + one router per resource
│   │   ├── controllers/
│   │   ├── services/
│   │   │   ├── finance/            # financeService + formulas.js (pure functions)
│   │   │   ├── inventory/
│   │   │   ├── orders/             # orderService, orderStateMachine
│   │   │   ├── payments/
│   │   │   ├── subscriptions/
│   │   │   │   └── adapters/       # sandboxAdapter.js, (later) playBillingAdapter.js, chapaAdapter.js
│   │   │   ├── sync/
│   │   │   └── ...
│   │   ├── repositories/
│   │   ├── validators/
│   │   ├── jobs/
│   │   ├── utils/
│   │   ├── app.js                  # express app (no listen) — imported by tests
│   │   └── server.js               # listen + graceful shutdown
│   ├── tests/
│   │   ├── unit/
│   │   ├── integration/
│   │   └── helpers/                # test DB reset, factories, auth helpers
│   ├── .env.example
│   └── package.json
├── mobile/
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/                    # MarginMateApp, bootstrap, providers overrides
│   │   ├── core/
│   │   │   ├── config/             # env (dart-define), constants
│   │   │   ├── routing/            # GoRouter, guards, route names
│   │   │   ├── theme/              # colors, typography, spacing, component themes
│   │   │   ├── l10n/               # ARB files (app_en.arb, app_am.arb)
│   │   │   ├── db/                 # Drift database, tables, migrations
│   │   │   ├── network/            # Dio client, interceptors, ApiException
│   │   │   ├── sync/               # outbox, sync engine, conflict store
│   │   │   ├── money/              # Money, CurrencyFormatter
│   │   │   ├── finance/            # Dart finance engine
│   │   │   └── utils/
│   │   ├── shared/                 # reusable widgets (MoneyText, StatCard, EmptyState, SyncChip, …)
│   │   └── features/
│   │       ├── auth/  onboarding/  dashboard/  products/  inventory/
│   │       ├── sales/ orders/  customers/  expenses/  analytics/  reports/
│   │       ├── notifications/  subscriptions/  staff/  settings/
│   │       └── <feature>/{data,domain,presentation}/
│   ├── test/                       # unit + widget tests mirroring lib/
│   ├── integration_test/
│   ├── assets/                     # fonts (Noto Sans Ethiopic), images, icons
│   ├── android/
│   └── pubspec.yaml
├── shared/
│   └── test-vectors/
│       └── finance/                # JSON vectors used by BOTH test suites
├── docs/
│   ├── PRD.md  ARCHITECTURE.md  DATABASE.md  API.md  FINANCIAL_RULES.md
│   ├── SUBSCRIPTIONS.md  UX_DESIGN.md  ROADMAP.md  RISKS.md  DEV_SETUP_WINDOWS.md  PROGRESS.md
│   └── (later) TEST_PLAN.md  DEPLOYMENT.md  PLAY_STORE_LAUNCH.md  SECURITY_CHECKLIST.md
├── .gitignore
└── README.md
```

Differences from the brief's structure: `shared/test-vectors/` added (finance parity); `backend/src/db/` and `jobs/` added; Flutter `data/`/`services/` are inside `core/` and each feature instead of top-level, to keep features self-contained.
