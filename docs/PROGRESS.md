# MarginMate — Progress Log

## Phase status

| Phase | Status |
|---|---|
| 1. Product foundation & architecture | ✅ Documents delivered — awaiting your review/confirmation |
| 2. Backend & database | ⏳ Not started (waiting for confirmation) |
| 3–10 | ⏳ Not started |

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

## Open decisions (need your answer before/during Phase 2)

| ID | Question | Recommendation |
|---|---|---|
| OPEN-1 | Should Free accounts sync to the cloud (single device), or be local-only? | Free syncs (one device); Pro = multi-device + full history + exports. See ARCHITECTURE §2. |
| OPEN-2 | Costing method: moving weighted average (recommended) vs FIFO? | Weighted average — simpler, offline-friendly; FIFO can come later if users ask. |
| OPEN-3 | Revenue recognition for orders at **Shipped** (or Delivered if Shipped skipped)? | Yes. Alternative: Delivered only (simpler for cash-on-delivery sellers but stock and revenue diverge while in transit). |
| OPEN-4 | Quantities integer-only in MVP? | Yes; fractional quantities v1.2. |
| OPEN-5 | 14-day Pro trial? | Yes, once per business — but only meaningful once a compliant payment path exists. |
| OPEN-6 | Email provider for verification/reset in production | Decide in Phase 10; dev uses console transport. |
| OPEN-7 | Will you launch paid plans at v1.0, or Free-only first while payment research completes? | Free-only internal/closed testing; switch on paid plans once compliant (SUBSCRIPTIONS §5.3). |

## Deferred deliverables (scheduled for later phases)
`docs/TEST_PLAN.md` (Phase 9, started Phase 2), `docs/DEPLOYMENT.md` (Phase 10), `docs/PLAY_STORE_LAUNCH.md` (Phase 10), `docs/PAYMENTS_RESEARCH.md` (before Phase 8), `docs/SECURITY_CHECKLIST.md` (Phase 9).

## Known issues
None (no code yet).
