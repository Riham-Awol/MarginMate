# MarginMate — API Architecture

Base URL: `https://<host>/api/v1` · JSON over HTTPS · Swagger UI at `/api/docs` (dev/staging; protected in production) generated from the Zod validators.

## 1. Conventions

### 1.1 Resource scoping
All business data lives under `/businesses/:businessId/...`. The `businessScope` middleware rejects the request with `404 NOT_FOUND` (not 403, to avoid confirming existence) unless the caller is an active member. Entity IDs in paths are always looked up together with `businessId`.

### 1.2 Headers
| Header | Use |
|---|---|
| `Authorization: Bearer <accessToken>` | All protected routes |
| `Idempotency-Key: <uuid>` | **Required** on every POST/PATCH/DELETE that creates or changes financial or inventory data (sales, orders, payments, returns, stock, expenses). Optional elsewhere. |
| `If-Match: <version>` | Optional optimistic concurrency on PATCH of editable entities (alternatively `version` in the body). |
| `X-Device-Id` | Device UUID (used for sessions, order numbering, sync) |
| `Accept-Language` | Reserved. Error `message`s are English fallbacks; the app shows localized text by `code` (works offline, no server round-trip). |
| `X-Request-Id` | Optional; echoed back, generated if absent |

### 1.3 Responses
Success: `{ "data": ..., "meta": { "requestId", "nextCursor"? } }`. An idempotent replay returns the original stored body (including the original `requestId`) with header `Idempotent-Replayed: true`.
Error: `{ "error": { "code", "message", "details"?, "requestId" } }`

| HTTP | Codes (examples) |
|---|---|
| 400 | `VALIDATION_ERROR` (details = field errors) |
| 401 | `UNAUTHENTICATED`, `TOKEN_EXPIRED`, `INVALID_CREDENTIALS` |
| 403 | `FORBIDDEN` (role), `PLAN_LIMIT_REACHED`, `FEATURE_NOT_IN_PLAN` (details include required plan) |
| 404 | `NOT_FOUND` |
| 409 | `VERSION_CONFLICT`, `INSUFFICIENT_STOCK`, `INVALID_TRANSITION`, `IDEMPOTENCY_KEY_REUSED`, `DUPLICATE_SKU` |
| 422 | `BUSINESS_RULE_VIOLATION` (e.g. allocation exceeds payment) |
| 429 | `RATE_LIMITED` |
| 500 | `INTERNAL_ERROR` (no stack traces, request ID only) |

Money is always a **string** with 2 dp (`"1250.00"`), unit costs 4 dp; every money object includes `currency`. Timestamps are ISO-8601 UTC; business dates `YYYY-MM-DD`.

### 1.4 Pagination, filtering, sorting
- Cursor pagination: `?limit=50&cursor=<opaque>` (max 100). `meta.nextCursor` null at end.
- Filters as query params (`?status=NEW,CONFIRMED&customerId=...&from=2026-01-01&to=2026-01-31&q=dress`).
- Sorting: `?sort=-createdAt` / `?sort=name` from a per-endpoint allow-list.

### 1.5 Rate limits (initial)
| Scope | Limit |
|---|---|
| `POST /auth/login`, `/auth/forgot-password`, `/auth/reset-password` | 5/min per IP+email, 30/hour per IP |
| Emailed codes (`forgot-password`) | 5/hour per email (`RATE_LIMIT_CODES_PER_HOUR`) |
| A 6-digit code | 5 wrong attempts, then it is used up (`INVALID_CODE`, `details.attemptsRemaining`) |
| `POST /auth/register` | 10/hour per IP |
| Authenticated API | 300/min per user |
| `POST /sync/push` | 60/min per device |
| Webhooks | Not user-limited; signature required |

### 1.6 Roles & permissions
Permissions (examples): `products.read`, `products.write`, `inventory.adjust`, `costs.read`, `orders.write`, `payments.write`, `payments.void`, `returns.write`, `expenses.read`, `expenses.write`, `reports.read`, `customers.write`, `staff.manage`, `billing.manage`, `business.manage`.
Default role sets: **Owner** = all; **Manager** = all except `staff.manage`, `billing.manage`, `business.manage`(delete); **Staff** = `products.read`, `orders.write`, `customers.write`, `payments.write`. Fields such as `avgUnitCost`, `cogs`, profit figures are stripped when the caller lacks `costs.read`.

## 2. Endpoint catalogue

**Implementation status (Phase 3):** implemented and tested — §2.1 System, §2.2 Auth & profile (except `/me/export`, v1.1), §2.3 Businesses & staff (incl. payment methods and audit log), and from §2.12 the plan catalogue and `GET /businesses/:bid/entitlements`. Everything else is designed here and built in its phase. The live, authoritative contract is Swagger at `/api/docs`, generated from the same Zod validators that check requests.


Legend — Ent.: entitlement required beyond Free; Idem.: Idempotency-Key required.

### 2.1 System
| Method | Path | Description |
|---|---|---|
| GET | `/health` | Liveness (no DB) |
| GET | `/health/ready` | Readiness (DB ping) |
| GET | `/meta/app-config` | Min supported app version, feature flags, supported currencies/locales |

### 2.2 Auth & profile
Codes instead of links: emails carry a 6-digit code typed into the app, so no deep-link or web page is needed and links can't be phished or pre-fetched by mail scanners. Codes are stored only as HMAC hashes.

| Method | Path | Description |
|---|---|---|
| POST | `/auth/register` | `{fullName, email, password, preferredLocale}` → user + tokens; sends verification email |
| POST | `/auth/login` | `{email, password, deviceId}` → `{accessToken, refreshToken, user, businesses[]}` |
| POST | `/auth/refresh` | `{refreshToken, deviceId}` → rotated pair; reuse → family revoked, 401 |
| POST | `/auth/logout` | Revoke current device's refresh token |
| POST | `/auth/logout-all` | Revoke all sessions |
| POST | `/auth/verify-email` | Authenticated. `{code}` — the 6-digit code from the email (valid 24 h). `ALREADY_VERIFIED` if done |
| POST | `/auth/resend-verification` | Authenticated. Emails a new code (older codes stop working) |
| POST | `/auth/forgot-password` | `{email}` → always 202 (no account enumeration); emails a 6-digit code valid 15 min |
| POST | `/auth/reset-password` | `{email, code, newPassword}` → revokes all sessions. Wrong/expired code or unknown email → `INVALID_CODE` |
| GET / PATCH | `/me` | Profile (name, phone, locale) |
| POST | `/me/change-password` | `{currentPassword, newPassword}` |
| POST | `/me/devices` | Register device / FCM token |
| GET | `/me/invitations` | Pending staff invitations addressed to my email |
| POST | `/me/invitations/:id/accept` | Join the business. Requires a verified email (`EMAIL_NOT_VERIFIED`) |
| DELETE | `/me` | Request account deletion (`{password}`); 7-day grace, then purge/anonymize |
| GET | `/me/export` | Data export request (async, emailed link) — v1.1 |

### 2.3 Businesses & staff
| Method | Path | Notes |
|---|---|---|
| POST | `/businesses` | Create (onboarding); seeds default location, payment methods, Free subscription |
| GET | `/businesses` | Businesses the user belongs to |
| GET / PATCH | `/businesses/:bid` | Profile & settings (`business.manage`) |
| GET | `/businesses/:bid/members` | |
| POST | `/businesses/:bid/members` | Invite by email + role — Ent. `staff` |
| PATCH | `/businesses/:bid/members/:mid` | Role/permissions |
| DELETE | `/businesses/:bid/members/:mid` | Remove (revokes access immediately) |
| GET / POST / PATCH | `/businesses/:bid/payment-methods[/:id]` | Configurable payment methods |
| GET | `/businesses/:bid/audit-logs` | Owner/Manager; Ent. `staffActivity` for staff filters |

### 2.4 Catalogue
| Method | Path | Notes |
|---|---|---|
| GET | `/businesses/:bid/products` | `q`, `categoryId`, `supplierId`, `stockStatus=low,out,in`, `archived`, sort `name,price,quantity,createdAt` |
| POST | `/businesses/:bid/products` | With variants (default variant if none) and optional initial stock — Idem.; checks product limit |
| GET | `/businesses/:bid/products/:id` | Incl. variants, stock, stats |
| PATCH | `/businesses/:bid/products/:id` | Version-checked |
| POST | `/businesses/:bid/products/:id/archive` · `/unarchive` | Unarchive re-checks limit |
| DELETE | `/businesses/:bid/products/:id` | Only if no history; else 409 → archive |
| POST | `/businesses/:bid/products/:id/variants` | Ent. `variants` (beyond default) |
| PATCH / DELETE | `/businesses/:bid/variants/:vid` | |
| GET | `/businesses/:bid/variants/lookup?barcode=` | Barcode/SKU lookup |
| CRUD | `/businesses/:bid/categories`, `/businesses/:bid/suppliers` | |

### 2.5 Inventory
| Method | Path | Notes |
|---|---|---|
| GET | `/businesses/:bid/inventory` | Stock levels with available/reserved/quarantine, value (costs.read) |
| GET | `/businesses/:bid/inventory/low-stock` | |
| GET | `/businesses/:bid/variants/:vid/movements` | Stock history (paged) |
| POST | `/businesses/:bid/inventory/adjustments` | `{variantId, quantityDelta | countedQuantity, reason: DAMAGED|LOST|COUNT_CORRECTION|OTHER, notes}` — Idem., `inventory.adjust` |
| POST | `/businesses/:bid/purchases` | Stock purchase (received purchase order, updates avg cost, optional supplier payment) — Idem. |
| GET | `/businesses/:bid/purchases[/:id]` | |
| GET | `/businesses/:bid/inventory/valuation` | |

### 2.6 Sales & orders
| Method | Path | Notes |
|---|---|---|
| POST | `/businesses/:bid/sales` | Quick sale: items, discounts, delivery fields, customer, initial payment(s) → fulfilled immediately — Idem. |
| POST | `/businesses/:bid/orders` | Create order (status NEW or CONFIRMED) — Idem. |
| GET | `/businesses/:bid/orders` | `kind`, `status`, `paymentStatus`, `customerId`, `from/to`, `q` (number/customer) |
| GET | `/businesses/:bid/orders/:id` | Items, payments, returns, status history |
| PATCH | `/businesses/:bid/orders/:id` | Edit items/fees — only before fulfilment; adjusts reservations — Idem. |
| POST | `/businesses/:bid/orders/:id/status` | `{toStatus, note}` — state machine — Idem. |
| POST | `/businesses/:bid/orders/:id/cancel` | `{reason, paymentsHandling: CREDIT|REFUND}` — Idem. |
| POST | `/businesses/:bid/orders/:id/returns` | `{items:[{orderItemId, quantity}], reason}` → return in PENDING_INSPECTION — Idem. |
| POST | `/businesses/:bid/returns/:rid/inspect` | `{items:[{returnItemId, condition: RESTOCKED|DAMAGED}]}` — Idem. |
| GET | `/businesses/:bid/orders/:id/receipt.pdf` | Receipt PDF (server-side; app also renders locally offline) |
| GET | `/businesses/:bid/orders/:id/share-text` | Localized text for WhatsApp/Telegram |

Order state machine:

```
NEW → CONFIRMED → PREPARING → READY → SHIPPED → DELIVERED
 │        │           │         │        │          │
 └────────┴───────────┴─────────┴→ CANCELLED       └→ (PARTIALLY_)RETURNED via return
                                         SHIPPED ──→ RETURNED via return (failed delivery)
Skips allowed forward (e.g. CONFIRMED → DELIVERED). Reserve at CONFIRMED; deduct at SHIPPED
(or DELIVERED if SHIPPED skipped); NEW → SHIPPED/DELIVERED reserves+deducts atomically.
```

### 2.7 Payments & customers
| Method | Path | Notes |
|---|---|---|
| POST | `/businesses/:bid/payments` | `{direction, purpose, customerId?, amount, methodId, receivedAt, allocations?: [{orderId, amount}] | autoAllocate}` — Idem. |
| POST | `/businesses/:bid/payments/:id/void` | `{reason}` — `payments.void`, audit-logged — Idem. |
| GET | `/businesses/:bid/payments` | Filters: customer, method, direction, dates |
| CRUD | `/businesses/:bid/customers[/:id]` | `q` matches name/phone; soft delete |
| GET | `/businesses/:bid/customers/:id/summary` | Total purchases, outstanding, credit, last order |
| GET | `/businesses/:bid/customers/:id/orders` · `/payments` | History |
| GET | `/businesses/:bid/receivables` | Customers with outstanding balances, aging buckets (0–7, 8–30, 31+ days) — Ent. `customerBalances` for detail |

### 2.8 Expenses
| Method | Path | Notes |
|---|---|---|
| GET / POST | `/businesses/:bid/expenses` | Filters: category, kind, method, dates, `q`; POST Idem. |
| GET / PATCH / DELETE | `/businesses/:bid/expenses/:id` | Soft delete; before/after audit |
| CRUD | `/businesses/:bid/expense-categories` | System categories read-only |
| CRUD | `/businesses/:bid/recurring-expenses` | |
| GET | `/businesses/:bid/expenses/summary?from&to&groupBy=category|month` | |

### 2.9 Analytics & reports
All accept `from`, `to` (business dates) or `range=today|yesterday|this_week|this_month|last_month`. History limited by plan (`historyDays`).

| Method | Path | Notes |
|---|---|---|
| GET | `/businesses/:bid/dashboard` | KPIs, low stock, best sellers, recent transactions |
| GET | `/businesses/:bid/analytics/profit` | Revenue, COGS, gross, direct, contribution, opex, net |
| GET | `/businesses/:bid/analytics/cash` | Cash collected by method, refunds |
| GET | `/businesses/:bid/analytics/trends?interval=day|week|month` | Ent. `advancedAnalytics` beyond 30 days |
| GET | `/businesses/:bid/analytics/products?metric=units|revenue|profit|slow` | Ent. `advancedAnalytics` for profit/slow |
| GET | `/businesses/:bid/analytics/inventory-valuation` | |
| POST | `/businesses/:bid/reports` | `{type: PROFIT_LOSS|SALES|EXPENSES|INVENTORY|RECEIVABLES, format: PDF|CSV, from, to}` → file (sync if small) — Ent. `exports` |

### 2.10 Notifications
| Method | Path |
|---|---|
| GET | `/businesses/:bid/notifications` |
| POST | `/businesses/:bid/notifications/:id/read` · `/read-all` |
| GET / PUT | `/businesses/:bid/notification-preferences` |

### 2.11 Files
| Method | Path | Notes |
|---|---|---|
| POST | `/businesses/:bid/files/upload-url` | `{purpose, mimeType, sizeBytes, sha256}` → signed PUT URL + fileId |
| POST | `/businesses/:bid/files/:id/complete` | Server verifies object exists, size, magic bytes |
| GET | `/businesses/:bid/files/:id/url` | Short-lived signed GET URL |

### 2.12 Subscriptions
| Method | Path | Notes |
|---|---|---|
| GET | `/subscription-plans?region=ET` | Public plan catalogue (prices from DB) |
| GET | `/businesses/:bid/subscription` | Current subscription + status |
| GET | `/businesses/:bid/entitlements` | Effective entitlements & usage (products used / limit) |
| POST | `/businesses/:bid/subscription/checkout` | `{planCode, priceId, provider}` → provider-specific checkout payload — `billing.manage` |
| POST | `/businesses/:bid/subscription/verify` | `{provider, purchaseToken | txRef}` → server verifies with provider |
| POST | `/businesses/:bid/subscription/cancel` | Cancel at period end |
| POST | `/businesses/:bid/subscription/restore` | Re-link a store purchase to this business |
| GET | `/businesses/:bid/subscription/payments` | Payment history |
| POST | `/webhooks/payments/:provider` | Raw body, signature verified, idempotent; no auth header |
| POST | `/dev/sandbox-payments/:id/complete` | **Development only** — mounted only when `PAYMENTS_SANDBOX_ENABLED=true` and `NODE_ENV!=='production'` |

### 2.13 Synchronization
| Method | Path | Notes |
|---|---|---|
| POST | `/businesses/:bid/sync/push` | Batch of ≤ 50 operations → per-op results (see ARCHITECTURE §6.3) |
| GET | `/businesses/:bid/sync/changes?cursor=&limit=` | Change feed → `{changes: [{entityType, entityId, operation, data}], nextCursor, hasMore}`; `410 RESYNC_REQUIRED` if cursor compacted |
| GET | `/businesses/:bid/sync/bootstrap?entity=products&cursor=` | Initial/full download per entity type |
| GET | `/businesses/:bid/sync/status?deviceId=` | Server cursor, last push, open conflicts count |
| GET | `/businesses/:bid/sync/conflicts` | Open conflicts |
| POST | `/businesses/:bid/sync/conflicts/:id/resolve` | `{resolution: KEEP_CLIENT|KEEP_SERVER|MERGED, data?}` |

Supported operation types (v1): `product.create|update|archive`, `variant.create|update`, `category.upsert`, `supplier.upsert`, `customer.create|update|delete`, `sale.create`, `order.create|update|status|cancel`, `return.create|inspect`, `payment.record|void`, `stock.adjust`, `purchase.create`, `expense.create|update|delete`.

## 3. Example: create a quick sale

```http
POST /api/v1/businesses/6f1c…/sales
Authorization: Bearer eyJ…
Idempotency-Key: 0193c2a8-5b0e-7c1d-9a2f-3e4d5c6b7a81
X-Device-Id: 0193c1f0-…

{
  "id": "0193c2a8-5b0e-7c1d-9a2f-3e4d5c6b7a80",
  "orderNumber": "A7-0042",
  "customerId": null,
  "channel": "WALK_IN",
  "items": [{ "id": "0193…", "variantId": "0193…", "quantity": 2, "unitPrice": "500.00", "lineDiscount": "0.00" }],
  "orderDiscount": "0.00",
  "deliveryFeeCharged": "0.00",
  "deliveryCost": "0.00",
  "packagingCost": "10.00",
  "payments": [{ "id": "0193…", "methodId": "0193…", "amount": "1000.00" }],
  "occurredAt": "2026-12-17T09:14:03Z"
}
```

`201` → the stored sale with server-computed `cogsTotal`, `paymentStatus: "PAID"`, stock after. Replaying the same request returns the same body with `200` and header `Idempotent-Replayed: true`.

## 4. API test collection

A Postman/Bruno collection (`backend/tests/api/marginmate.bruno/`) and the Swagger JSON are delivered in Phase 2 and extended each phase.
