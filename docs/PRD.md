# MarginMate — Product Requirements Document

> **Your business. Your numbers. Your growth.**

| | |
|---|---|
| Status | Phase 1 — approved for design, not yet implemented |
| Platform | Android first (Flutter), iOS later from the same codebase |
| Launch market | Ethiopia (ETB, English + Amharic), then international |
| Last updated | 2026-12-17 |

---

## 1. Problem

Small online sellers in Ethiopia (Instagram, Telegram, TikTok, WhatsApp) and small shops run their business from notebooks, chat history and memory. They typically:

- do not know exactly how much stock they have, so they promise items they don't have;
- confuse **money received** with **profit** ("I sold 40,000 ETB this month" — but bought stock for 35,000);
- lose track of who still owes them money (credit sales to friends, cash-on-delivery that never came back);
- forget delivery and packaging costs, which eat most of their margin on low-priced items;
- cannot tell which products actually make money.

Existing accounting tools are too complex, assume a bookkeeper, need constant internet, and are priced in USD.

## 2. Product vision and positioning

MarginMate is a **simple daily business assistant**, not accounting software. It answers four questions every day:

1. What do I have? (stock)
2. What did I sell, and who still owes me? (orders, receivables)
3. What did I spend? (expenses)
4. Did I actually make money? (profit, not revenue)

Design principles:

- **Plain language.** "Money you received" and "Profit after costs", not "Accounts receivable" and "Contribution margin". Accounting terms appear only in reports, with a one-line explanation.
- **Works offline.** Connectivity and power cuts are normal; the app must never block a sale because the network is down.
- **Fast entry.** Recording a cash sale of one product must take < 15 seconds and ≤ 5 taps after the product exists.
- **Trustworthy numbers.** Every number on the dashboard can be tapped to see the records behind it.
- **Affordable.** Priced in ETB, free tier useful on its own.

## 3. Target users and personas

| Persona | Description | Key needs |
|---|---|---|
| **Hana — Instagram clothing reseller** (primary) | 24, sells imported clothes and shoes from home, takes orders via DM, delivers through a motorbike courier, 80–200 items, mostly sizes/colors. | Variants, order status, delivery costs, who paid / who owes, WhatsApp/Telegram sharing of order summaries. |
| **Dawit — perfume & cosmetics seller on Telegram** | 30, buys stock in bulk from Dubai or Merkato, sells to a Telegram channel, many credit sales to repeat customers. | Cost tracking when purchase prices change, customer balances, best-selling items. |
| **Meseret — small retail shop owner** | 40, physical shop with one helper, mostly walk-in cash sales, low digital literacy, Amharic preferred. | Very fast cash sale, Amharic UI, low-stock alerts, staff account with limited permissions. |
| **Electronics reseller** | Sells phones/accessories, higher unit value, needs serial/barcode. | Barcode scan, accurate profit per item, returns handling. |

Assumptions to validate in customer interviews before launch (see ROADMAP): willingness to pay ETB 199/month, which mobile money methods they use (telebirr, CBE Birr, M-Pesa Ethiopia, bank transfer), share of Amharic-first users, Android version/RAM of typical devices.

## 4. Scope: MVP vs future

### 4.1 MVP (v1.0 — first Play Store release)

| Area | In MVP |
|---|---|
| Auth | Register, login, logout, email verification, forgot/reset password, refresh-token sessions, profile, account deletion. |
| Onboarding | Business name, type, country, currency (ETB default for Ethiopia), language (English/Amharic), optional logo & contact, optional first product. |
| Products | CRUD, archive, image, category, SKU/barcode (manual entry + camera scan), purchase cost, selling price, low-stock threshold, supplier, variants (size/color), search/filter/sort. |
| Inventory | Append-only stock movement ledger (initial, purchase/stock-in, sale, return, damaged, manual adjustment), stock history per product, low-stock & out-of-stock list, inventory valuation. One default location per business. |
| Sales | Quick sale (immediate fulfilment), multiple items, discounts, delivery fee charged, delivery & packaging cost, customer, payment method, paid / partial / unpaid, receipt PDF, share as text/PDF. |
| Orders | Full status workflow (New → Confirmed → Preparing → Ready → Shipped → Delivered; Cancelled; Returned), reservation & deduction rules, status history, notes, WhatsApp/Telegram share. |
| Returns & refunds | Return items from a fulfilled sale/order, inspection (restock vs damaged), separate refund records. |
| Customers | CRUD, phone, notes, order history, total purchases, outstanding balance, record payment, payment history, call/WhatsApp shortcut. |
| Expenses | CRUD with audit trail, categories, payment method, receipt photo, notes, recurring reminders, category breakdown, monthly view. |
| Dashboard | Sales, gross profit, expenses, net profit estimate, receivables, active orders, inventory value, low stock, best sellers, recent transactions, date filters. |
| Analytics & reports | Revenue, COGS, gross profit, direct costs, operating expenses, net profit, cash collected, receivables, inventory value, # sales, AOV, best-selling / most profitable / slow-moving products, monthly trend. PDF + CSV export (Pro). |
| Notifications | In-app + push: low stock, out of stock, overdue orders, unpaid balances, recurring expense due. Preferences per type. |
| Offline | All daily operations offline; operation queue; idempotent sync; conflict list; sync status indicator. |
| Subscriptions | Plans, entitlements, Free limits enforced server-side, sandbox payment adapter (dev only), subscription screens. Production payment provider only after compliance research (see SUBSCRIPTIONS.md). |
| Staff (Business plan) | Invite staff by email, roles (Owner / Manager / Staff), basic permissions, staff activity in audit log. |
| Localization | English + Amharic, ARB-based, ready for Afaan Oromo / Tigrinya / others. |

### 4.2 Future (post-MVP, designed-for but not built)

| Feature | Version | Notes |
|---|---|---|
| Multiple inventory locations + transfers UI | v1.1 | Schema supports locations from day 1; MVP uses a single default location. |
| Purchase order workflow (draft → ordered → received, partial receipt) | v1.1 | MVP records purchases as immediately-received stock-ins (stored as a received purchase order). |
| Supplier balances (what *I* owe suppliers) | v1.1 | |
| Ethiopian calendar display option | v1.1 | Data stays in Gregorian UTC; display-only conversion. High value for Amharic users. |
| Afaan Oromo, Tigrinya translations | v1.1 | Needs native-speaker review. |
| Fractional quantities (weight, ml) | v1.2 | MVP quantities are integers. |
| Multi-currency transactions with FX rates | v1.2 | MVP: every transaction is in the business's currency at creation time; schema stores currency explicitly. |
| Online catalogue link / mini store page | v1.3 | |
| Telegram bot order capture | v1.3 | |
| iOS release | v1.x | Flutter codebase; needs Apple account and App Store billing review. |
| Web dashboard for owners | v2 | |
| Tax (VAT/TOT) reports | v2 | Requires Ethiopian tax expert review; MarginMate must not present itself as tax software before then. |

Explicitly **out of scope**: double-entry general ledger, payroll, bank feeds, AI features.

## 5. Functional requirements (summary)

Detailed rules live in the referenced documents; this section lists the testable requirements.

### FR-1 Authentication & accounts
- FR-1.1 Register with full name, email, password (≥ 8 chars, not in a common-password list). Phone optional.
- FR-1.2 Email verification link/code; unverified users can use the app but are reminded; password reset requires a verified or verifiable email.
- FR-1.3 Access token (15 min) + rotating refresh token (30 days, rotation with reuse detection). Logout revokes the refresh token for that device. "Log out all devices" revokes all.
- FR-1.4 Account deletion from inside the app and via a public web instruction page (Play policy requirement — verify current wording at launch).

### FR-2 Business & onboarding
- FR-2.1 A user can own one business on Free; schema supports many.
- FR-2.2 Business currency defaults from country (Ethiopia → ETB). Changing currency later affects **only new** transactions and shows a warning.
- FR-2.3 Onboarding is ≤ 4 screens and skippable after business name.

### FR-3 Products & inventory
- FR-3.1 Every product has ≥ 1 variant; a product "without variants" has one hidden default variant. Stock, price, cost, SKU and barcode live on the variant.
- FR-3.2 Stock quantity is never written directly. It changes only through a stock movement with type, quantity, before/after, user, reference and notes.
- FR-3.3 Archiving hides a product from selling but keeps it in history and reports. Hard delete is allowed only for products with no movements or sales.
- FR-3.4 SKU and barcode are unique per business when present.
- FR-3.5 Low-stock alert fires when available quantity ≤ threshold (crossing event, de-duplicated).

### FR-4 Sales & orders
- FR-4.1 A **sale** is an order of kind `SALE` created directly as fulfilled; an **order** follows the status workflow. Both share one data model.
- FR-4.2 Stock is **reserved** on Confirm and **deducted** on Ship (or on Delivered if Ship was skipped). Each deduction happens exactly once per order item (enforced by state, not by UI).
- FR-4.3 Overselling is blocked unless the business enables "Allow selling without stock" (backorder). Offline sales that conflict are accepted and flagged (see ARCHITECTURE §6).
- FR-4.4 Payment status is derived: Paid / Partially paid / Unpaid / Refunded — never typed manually.
- FR-4.5 Receipt PDF and share text available for any sale/order.

### FR-5 Returns
- FR-5.1 Returned goods enter a **quarantine** bucket; they become sellable only when the user marks them "Restock". "Damaged" writes them off.
- FR-5.2 A return reverses revenue and COGS at the original sale's prices and cost snapshot.
- FR-5.3 Refunds are separate money-out records and may differ from the returned value.

### FR-6 Expenses
- FR-6.1 Edits and deletes are soft and audit-logged with before/after values.
- FR-6.2 Inventory purchases are not operating expenses; entering one via the expense form prompts the user to record a stock purchase instead (see FINANCIAL_RULES §4).
- FR-6.3 Recurring expenses create a reminder and a pre-filled draft; they are never posted silently.

### FR-7 Customers
- FR-7.1 Phone numbers are stored as entered and normalized (E.164) for search and duplicate warnings.
- FR-7.2 Customer balance = derived from orders, returns, payments, refunds — never a stored editable number.
- FR-7.3 A customer payment can be allocated to specific orders, or auto-allocated oldest-first.

### FR-8 Dashboard, analytics, reports
- FR-8.1 All figures computed from stored records with the rules in FINANCIAL_RULES.md.
- FR-8.2 Date filters: Today, Yesterday, This week, This month, Last month, Custom. Week starts Monday by default (configurable). Dates are evaluated in the business's timezone (default Africa/Addis_Ababa).
- FR-8.3 Revenue, profit and cash collected are always shown as distinct, labelled figures.
- FR-8.4 Exports: PDF and CSV (UTF-8 with BOM so Excel opens Amharic correctly).

### FR-9 Notifications
- FR-9.1 Types: low stock, out of stock, overdue order, unpaid balance, slow-moving product, recurring expense due, subscription expiring.
- FR-9.2 Per-type on/off; quiet hours.

### FR-10 Offline & sync
- FR-10.1 All MVP daily operations work offline (see ARCHITECTURE §6).
- FR-10.2 Each operation has a client-generated UUID that the server treats as an idempotency key; replays never duplicate records.
- FR-10.3 Visible states: Online, Offline, Syncing, Synced, Sync failed (with retry). Pending count visible.
- FR-10.4 Conflicts are listed for the user; nothing is silently overwritten.

### FR-11 Subscriptions
- FR-11.1 Plans, prices and limits configured in the database, not in app code.
- FR-11.2 Entitlements are computed and enforced by the server; the app caches them only for UX.
- FR-11.3 Downgrades never delete data; over-limit data becomes read-only.

### FR-12 Staff (Business plan)
- FR-12.1 Roles: Owner (everything), Manager (everything except billing, staff and business deletion), Staff (sales/orders/customers; cannot see costs or profit by default; cannot edit or delete financial records).
- FR-12.2 All staff actions are attributed in movements and audit logs.

## 6. Non-functional requirements

| Category | Requirement |
|---|---|
| Performance | Cold start < 3 s on a 2 GB RAM Android 9 device; list screens scroll at 60 fps with 5,000 products; dashboard renders from local data < 500 ms. |
| Device support | Android 7.0 (API 24)+ target; tested on low-end devices and small screens (360×640 dp). |
| Data size | Target ≤ 50 MB local DB for a typical business; product images compressed to ≤ 300 KB. |
| Network | Works on 2G/3G; sync payloads compressed (gzip), batched, resumable. |
| Accuracy | Money in decimal (server) / integer minor units (client); zero floating-point money arithmetic. Finance results identical on server and client for shared test vectors. |
| Security | OWASP ASVS L1 baseline; business-level isolation on every query; secrets only in env vars. |
| Availability | Backend 99.5% monthly target; app fully usable when backend is down. |
| Privacy | Collect minimum personal data; customer data belongs to the business; data export and deletion supported. |
| Localization | All user-facing strings in ARB files; no concatenated sentences; Ethiopic font (Noto Sans Ethiopic) bundled. |
| Accessibility | Touch targets ≥ 48 dp; contrast AA; supports system font scaling up to 130% without clipping. |

## 7. Success metrics (first 6 months after launch)

- Activation: ≥ 60% of new businesses record ≥ 1 sale within 48 h.
- Retention: ≥ 30% of activated businesses record a sale in week 4.
- Trust: < 0.5% of sync operations end in unresolved conflicts; zero confirmed duplicate-sale bugs.
- Conversion: ≥ 4% Free → paid (validate price first).
- Quality: ≥ 99.5% crash-free users (Play Console vitals).

## 8. Related documents

| Document | Contents |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | System architecture, stack decisions, folder structure, offline sync, security |
| [DATABASE.md](DATABASE.md) | Schema, ER diagram, constraints, indexes |
| [API.md](API.md) | API conventions and endpoint catalogue |
| [FINANCIAL_RULES.md](FINANCIAL_RULES.md) | Profit, revenue, cash, COGS, returns, rounding |
| [SUBSCRIPTIONS.md](SUBSCRIPTIONS.md) | Plans, entitlements, payment compliance plan |
| [UX_DESIGN.md](UX_DESIGN.md) | Design system, screen map, user flows |
| [ROADMAP.md](ROADMAP.md) | Solo-developer phase plan |
| [RISKS.md](RISKS.md) | Technical and business risk register |
| [DEV_SETUP_WINDOWS.md](DEV_SETUP_WINDOWS.md) | Windows 11 development setup |
| [PROGRESS.md](PROGRESS.md) | Record of completed work and open items |
