# MarginMate — Solo-Developer Implementation Roadmap

Assumption: one developer, ~25–30 focused hours per week, using AI assistance. Estimates include tests and documentation for each phase. Realistic total to a public Play Store release: **~7–9 months**. Buffers are deliberate — offline sync and payments are where solo projects slip.

| Phase | Scope | Estimate | Exit criteria (must be true to move on) |
|---|---|---|---|
| **1. Foundation & architecture** | PRD, architecture, DB design, API design, finance rules, UX system, roadmap, risks, dev setup | 1 week | Docs reviewed; open decisions answered (see PROGRESS.md); dev machine set up (`node -v`, `flutter doctor` clean, Postgres reachable). |
| **2. Backend & database** | Express app, config/env validation, logging, error handling, Prisma schema (full), migrations + raw SQL constraints, seed, auth (register/login/refresh rotation/logout/verify/reset), businesses, members & roles, business-scope middleware, idempotency middleware, Swagger, CI | 3–4 weeks | All auth & business endpoints integration-tested against real Postgres; cross-business access tests pass; Swagger complete. |
| **3. Flutter foundation & auth** | Project setup, theme/design tokens, l10n (en/am), GoRouter shell, Riverpod, Dio + token refresh, secure storage, Drift DB skeleton, auth & onboarding screens, business setup | 3 weeks | Register → onboard → dashboard empty state on a real device against local backend; widget tests for forms; token refresh tested. |
| **4. Products & inventory** | Product/variant/category/supplier CRUD (API + app), stock movements, purchases (stock-in), adjustments, inventory history, low stock, image upload, barcode scan | 4 weeks | Inventory invariant test (ledger Σ = levels) passes under concurrent requests; product limit enforced. |
| **5. Sales, orders, customers** | Sale & order model, state machine, reservations/deduction, payments & allocations, returns & inspection, refunds, customers & balances, receipts PDF, WhatsApp/Telegram sharing | 5 weeks | Finance vectors for sales/returns pass; double-deduction tests pass; e2e scenarios 1–9, 12–13 pass via API. |
| **6. Expenses, dashboard, analytics** | Expenses + audit, recurring rules, financeService, dashboard, analytics screens, reports, PDF/CSV export | 3–4 weeks | Backend and Dart finance engines pass all shared vectors; numbers match a hand-built spreadsheet for a 1-month sample business. |
| **7. Offline-first & sync** | Outbox, sync engine, push/pull endpoints, change log, conflicts, sync status UI, background sync | 4–5 weeks | Airplane-mode test script passes on two devices; duplicate-submission chaos test (random retries, killed app mid-sync) yields exactly-once records. |
| **8. Subscriptions & monetisation** | Payments research doc, plans/entitlements, enforcement, sandbox adapter, webhooks, subscription screens, (production adapter only if compliant path confirmed) | 2–3 weeks (+ external waiting time) | Entitlement tests pass; sandbox e2e (scenario 20) passes; written compliance conclusion. |
| **9. Testing & security** | Full test plan, E2E suite, security checklist (ASVS L1), performance on low-end device, responsive checks, bug fixing | 3 weeks | No open critical/high bugs; crash-free in internal testing; test execution summary written. |
| **10. Deployment & launch** | Render + managed Postgres + storage + FCM production setup, backups, monitoring, AAB signing, store listing, privacy policy, data safety, internal → closed → production testing tracks | 2–3 weeks (+ Play review time) | Internal testing track passing release checklist; closed test with ≥ 12 testers for 14 days if Play's current personal-account requirement applies (verify). |

**Total:** ~30–35 weeks. Phases 7 and 8 have the highest uncertainty.

### Parallel non-coding tasks (start now)
1. **Customer discovery (weeks 1–6):** interview 10–15 sellers (Instagram/Telegram/shops) — validate pricing, payment methods, Amharic needs, delivery practices. Adjust PRD before Phase 5.
2. **Payments research (start by Phase 4):** Google Play merchant eligibility for your situation, Chapa/other merchant onboarding. Answers can take weeks; don't let them block Phase 8.
3. **Legal basics (before Phase 10):** business registration/TIN if required for merchant accounts; privacy policy and terms drafted with a local advisor.
4. **Amharic translation review:** native speaker review of ARB files before closed testing.

### Release strategy
- v0.x internal testing (you + 3–5 friendly sellers) after Phase 7 — free, manual Pro grants.
- v1.0 closed testing → production after Phase 10.
- Monetisation switched on only when a compliant payment path is confirmed (feature flag; plans already enforced).
