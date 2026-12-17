# MarginMate

> **Your business. Your numbers. Your growth.**

MarginMate is an offline-first mobile business manager for online sellers, resellers and small shops — starting in Ethiopia (ETB, English & Amharic), built for international expansion. It tracks stock, sales, orders, customers, expenses and **real profit**.

## Status

**Phase 1 — product foundation & architecture (documentation).** No application code yet. See [docs/PROGRESS.md](docs/PROGRESS.md).

## Repository layout

```
marginmate/
├── backend/   Node.js + Express + Prisma + PostgreSQL API   (Phase 2)
├── mobile/    Flutter Android app (Riverpod, GoRouter, Drift) (Phase 3)
├── shared/    Cross-stack test vectors (finance parity)      (Phase 6)
└── docs/      Product, architecture and process documents
```

## Documentation

| Document | Purpose |
|---|---|
| [PRD](docs/PRD.md) | What we're building and for whom; MVP vs future |
| [Architecture](docs/ARCHITECTURE.md) | System design, stack, offline sync, security, folder structure |
| [Database](docs/DATABASE.md) | Schema and ER diagram |
| [API](docs/API.md) | REST conventions and endpoints |
| [Financial rules](docs/FINANCIAL_RULES.md) | How every number is calculated |
| [Subscriptions](docs/SUBSCRIPTIONS.md) | Plans, entitlements, payment compliance |
| [UX design](docs/UX_DESIGN.md) | Design system, screen map, user flows |
| [Roadmap](docs/ROADMAP.md) | Phase plan for a solo developer |
| [Risks](docs/RISKS.md) | Risk register and mitigations |
| [Windows setup](docs/DEV_SETUP_WINDOWS.md) | Development environment on Windows 11 |
| [Progress](docs/PROGRESS.md) | Completed work, open decisions |

## Security

Never commit secrets. Configuration comes from `.env` files (ignored) based on `.env.example` templates.
