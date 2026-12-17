# MarginMate — Risk Register

Likelihood/Impact: H = high, M = medium, L = low.

## 1. Offline synchronization

| # | Risk | L | I | Mitigation |
|---|---|---|---|---|
| S1 | Duplicate sales/payments from retries (timeout after server commit) | H | H | Client UUIDs + `sync_operations` unique `(business_id, op_id)` + stored results; online path uses same idempotency; chaos tests with forced timeouts and app kills. |
| S2 | Two devices sell the last unit offline → negative stock | M | M | Accept real-world sales, flag `NEGATIVE_STOCK` conflict, owner reconciles; online sales still blocked. Free plan is single-device, reducing exposure. |
| S3 | Silent overwrite of edits made on two devices | M | M | Versioned updates, field-level merge, conflict records with user choice. |
| S4 | Outbox stuck behind a permanently failing op | M | H | Permanent errors surfaced immediately with Retry/Edit/Discard; dependent ops blocked only if they reference the failed entity. |
| S5 | Local DB migration bug corrupts data on app update | L | H | Drift migration tests for every schema version; pending ops preserved; "re-download from server" recovery path. |
| S6 | Device clock wrong → sales in wrong period | M | M | Store `occurredAt` + `receivedAt`; flag skew > 48 h; server time used for ordering. |
| S7 | Change log grows/compacts → devices out of date | L | M | `410 RESYNC_REQUIRED` → full bootstrap with pending ops replayed after. |

## 2. Financial accuracy

| # | Risk | L | I | Mitigation |
|---|---|---|---|---|
| F1 | Floating-point errors | M | H | Decimal on server, int minor units on device, strings in JSON; lint rule banning `double` in money code. |
| F2 | Server and device compute different numbers | M | H | Shared JSON test vectors run in both CI suites. |
| F3 | Inventory purchases double-counted as expenses | H | H | `INVENTORY` category kind excluded from P&L; UI prompt redirects to stock purchase. |
| F4 | Historical profit changes after cost edits | M | H | Immutable cost snapshots on order/return items. |
| F5 | Rounding drift on discount allocation/partial returns | M | M | Largest-remainder allocation; last-unit absorption; property-based tests. |
| F6 | Users misread revenue as profit or cash | H | M | Separate labelled figures, ⓘ explanations, "Estimate" label on net profit. |
| F7 | Double stock deduction from status changes | M | H | State machine + DB unique constraint on SALE movement per order item. |
| F8 | Moving-average cost surprises users who expect "last purchase price" | M | L | Explain in product details ("Average cost"), show last purchase cost too. |

## 3. Payment compliance and monetisation

| # | Risk | L | I | Mitigation |
|---|---|---|---|---|
| P1 | Developer in Ethiopia cannot receive Google Play payouts | H (to verify) | H | Research gate before Phase 8; Free-only launch option; legitimate entity options only; no workarounds that misrepresent location/identity. |
| P2 | Using a local gateway for in-app subscriptions violates Play Payments policy | H | H | Do not ship external payment flows in the Play build unless an official program/exemption permits it; adapter design allows switching. |
| P3 | Local provider lacks recurring billing | M | M | Manual renewal with clear disclosure (where compliant); grace periods; reminders. |
| P4 | Willingness to pay below ETB 199 | M | M | Customer interviews; configurable prices; trial data. |
| P5 | Webhook spoofing grants free Pro | M | H | Signature verification + provider re-verification + idempotent events. |
| P6 | FX volatility vs USD-denominated infrastructure costs | M | M | Keep infra on free/cheap tiers; review prices quarterly (configurable). |

## 4. Security & privacy

| # | Risk | L | I | Mitigation |
|---|---|---|---|---|
| X1 | IDOR across businesses | M | H | Path scoping + membership middleware + repository `businessId` requirement + automated cross-tenant tests for every route. |
| X2 | Staff sees costs/profit or edits finances | M | M | Permission sets; serializer field stripping; tests per role. |
| X3 | Token theft | L | H | Short-lived JWT, rotating hashed refresh tokens with reuse detection, secure storage, remote logout. |
| X4 | Secrets committed | M | H | `.gitignore`, `.env.example`, GitHub secret scanning, pre-commit check (gitleaks optional). |
| X5 | Malicious file uploads | L | M | Signed URLs, MIME/magic-byte/size checks, private bucket. |
| X6 | Lost/shared phone exposes business data | M | M | App lock (v1.1), remote logout, minimal local token lifetime. |
| X7 | Personal data obligations (customer phone numbers) | M | M | Privacy policy, data export & deletion, minimal collection; check Ethiopia's Personal Data Protection Proclamation (No. 1321/2024) obligations with an advisor. |

## 5. Delivery & operations

| # | Risk | L | I | Mitigation |
|---|---|---|---|---|
| D1 | Solo-developer scope creep | H | H | MVP list frozen per phase; future list in PRD; phase exit criteria. |
| D2 | Free hosting tiers sleep/expire | H | M | Verify Render terms; budget for the smallest paid instance before public launch; daily DB backups. |
| D3 | Low-end devices: slow/crashy | M | H | Test on 2 GB Android 9 device from Phase 3; image compression; pagination; avoid heavy animations. |
| D4 | Poor Amharic translation quality | M | M | Native reviewer; avoid idioms; screenshot review per screen. |
| D5 | Play Store review/testing requirements delay launch | M | M | Start internal testing early; verify current closed-testing requirements for new personal developer accounts. |
| D6 | Email deliverability (verification/reset emails to spam) | M | M | Reputable transactional provider, SPF/DKIM on own domain; verification non-blocking. |
