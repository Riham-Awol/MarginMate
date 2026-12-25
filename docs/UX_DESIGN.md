# MarginMate — UX: Design System, Screen Map and User Flows

## 1. Design system

### 1.1 Colour tokens

| Token | Hex | Use |
|---|---|---|
| `navy` (primary) | `#14213D` | App bars, primary buttons, bottom nav selected, headings |
| `navy-700` | `#1F3157` | Pressed states, dark surfaces |
| `navy-50` | `#E8EBF2` | Selected chips, subtle fills |
| `background` | `#F4F6FA` | Screen background |
| `surface` | `#FFFFFF` | Cards, sheets, inputs |
| `emerald` (positive) | `#16A36A` | Profit, paid, in stock, success |
| `emerald-50` | `#E6F6EF` | Positive badge background |
| `amber` (warning) | `#F4A62A` | Low stock, partially paid, pending sync |
| `amber-50` | `#FEF4E2` | Warning badge background |
| `red` (negative) | `#DC4545` | Loss, unpaid/overdue, out of stock, destructive |
| `red-50` | `#FCE9E9` | Error badge background |
| `chart-blue` | `#3E5C9A` | Graph bars with no good/bad meaning; distinguishable from emerald when colour-blind |
| `text-primary` | `#14213D` | |
| `text-secondary` | `#5B6478` | |
| `border` | `#DDE2EC` | |

Accessibility: white on navy and navy on white exceed WCAG AA. Emerald, amber and red are **never used as text on white for small text** without a darker shade (`emerald-700 #0E7A4E`, `amber-800 #8A5A00`, `red-700 #B02E2E`), and status is never shown by colour alone (icon + label).
Dark theme: planned for v1.1; tokens are defined so it can be added without touching widgets.

### 1.2 Typography
- Latin: **Noto Sans**; Ethiopic: **Noto Sans Ethiopic** (both bundled as static TTFs under SIL OFL 1.1, so text renders offline). Inter was the first choice but is not distributed as static weights; Noto Sans pairs with the Ethiopic face by design. Font fallback order set so mixed Amharic/English text renders consistently.
- Scale (sp): Display 32/40 bold (dashboard hero number) · Headline 24/32 semibold · Title 18/24 semibold · Body 16/24 · Body-small 14/20 · Label 12/16 medium.
- Numbers use tabular figures (`FontFeature.tabularFigures()`) so amounts align in lists.
- Amharic text gets +10% line height.

### 1.3 Spacing, shape, elevation
- 4-pt grid: 4, 8, 12, 16, 24, 32. Screen padding 16.
- Radius: 12 cards, 10 inputs/buttons, 999 chips.
- Elevation: flat cards with 1 px border; elevation only for FAB, sheets, dialogs.
- Touch targets ≥ 48×48 dp.

### 1.4 Core reusable components (`lib/shared/widgets`)
`MoneyText` (formats, colours by sign optionally), `StatCard` (label, value, delta, tap-through), `StatusBadge` (order/payment/stock), `SyncStatusChip`, `EmptyState` (illustration, title, CTA), `ErrorState` (retry), `OfflineBanner`, `SkeletonList`, `SearchField`, `FilterChipsBar`, `DateRangeSelector`, `QuantityStepper`, `ProductPickerSheet` (search + barcode), `CustomerPickerSheet`, `PaymentMethodSelector`, `ConfirmDialog` (destructive variant), `PlanLockedBadge` / `UpgradeSheet`, `AppTextField` (validation, money/phone keyboards), `PrimaryButton` (loading state).

### 1.5 Formatting
- Money: `ETB 1,250.00` by default; option for `Br 1,250.00`; negative `−ETB 300.00` in red with a minus sign (not just colour).
- Dates: `17 Dec 2026` / Amharic month names via `intl`; relative for recent ("Today 09:14"). Ethiopian calendar display option planned (v1.1).
- Phone: display in local format `0911 23 45 67`, stored E.164.

### 1.6 Voice & copy
Plain, encouraging, short. Use "Money received", "Profit after costs", "Customers owe you". Each financial term has an ⓘ explanation sheet. All copy in ARB; no string concatenation.

## 2. Navigation & screen map

```
Splash
├── Welcome ── Register ── Verify email (non-blocking)
│          └─ Login ── Forgot password ── Reset password
└── Onboarding: Business setup → Currency → Language → First product (skippable)
    └── Main shell (bottom navigation)
        ├── 1 Home (Dashboard)
        │     ├── Date range selector
        │     ├── KPI detail (tap any card → underlying records)
        │     ├── Notifications
        │     └── Quick actions FAB: New sale · New order · Add expense · Add product · Record payment
        ├── 2 Products
        │     ├── Product list (search, filter, sort, scan)
        │     ├── Product details ─ Variants ─ Inventory history (ledger)
        │     ├── Add / Edit product (variants, initial stock, image)
        │     ├── Stock purchase (stock in)
        │     ├── Stock adjustment
        │     └── Low stock list
        ├── 3 Orders
        │     ├── Tabs: Active · Sales history · All
        │     ├── Create sale (quick)   ├── Create order
        │     ├── Order / Sale details ─ Status update ─ Record payment ─ Return ─ Receipt/Share
        │     └── Return inspection
        ├── 4 Analytics
        │     ├── Profit overview (Revenue → COGS → Gross → Direct → Expenses → Net waterfall)
        │     ├── Cash collected · Receivables · Products performance · Trends
        │     └── Reports (generate & export PDF/CSV)
        └── 5 More
              ├── Customers ─ Customer details ─ Add/Edit ─ Record payment ─ Payment history
              ├── Expenses ─ Add/Edit expense ─ Categories ─ Recurring
              ├── Reports
              ├── Suppliers
              ├── Staff (Business plan) ─ Invite ─ Permissions ─ Activity
              ├── Subscription ─ Plans ─ Subscription details ─ Payment history
              ├── Sync & data (status, pending, conflicts)
              ├── Settings (business profile, payment methods, language, currency, notifications, backorder, receipt)
              ├── Profile (account, password, devices, delete account)
              └── Help & support (FAQ, contact, privacy policy, terms)
```

Global elements: `SyncStatusChip` in app bars; offline banner when offline with pending changes; upgrade sheet when tapping a locked feature.

## 3. Key user flows

### F1 — First-run to first sale (target: < 3 minutes)
1. Welcome → Register (name, email, password) → lands in onboarding (email verification runs in background).
2. Business setup: name, type (chips: Clothing, Cosmetics, Perfume, Shoes & bags, Electronics, Retail shop, Other). Country preselected Ethiopia → currency ETB, language from device.
3. First product (skippable): name, selling price, purchase cost, quantity, optional photo.
4. Dashboard shows empty-state cards with "Record your first sale".
5. FAB → New sale → product → qty → payment method Cash → **Save** → success sheet: "Profit on this sale: ETB 340.00" + Share receipt.

### F2 — Quick cash sale (target: ≤ 5 taps, < 15 s)
FAB → New sale → search/scan product → (qty default 1) → Paid in full (default Cash) → Save.

### F3 — Instagram order with delivery and partial payment
Orders → New order → customer (search or create with phone) → items (variant size/colour) → delivery fee charged 100, delivery cost 80 → payment: 50% telebirr → Save as **Confirmed** (stock reserved) → Share order summary on WhatsApp/Telegram → later: Preparing → Shipped (stock deducted, revenue recognised) → Delivered → Record remaining payment → status Paid.

### F4 — Customer pays an old debt
More → Customers → "Customers owe you" filter → customer → Record payment → amount, method → auto-allocate oldest first (editable) → Save → balance updates.

### F5 — Return
Order details → Return items → choose items/qty → reason → Save (goods in quarantine) → Inspect: Restock / Damaged → optional Refund (amount, method).

### F6 — Add expense
FAB → Add expense → category grid → amount → date (today) → method → optional receipt photo → Save. If category = Product purchases → prompt to record stock purchase instead.

### F7 — Offline day
Phone loses signal → banner "Offline — changes are saved on this phone" → user records sales/expenses normally (chip shows pending count) → signal returns → chip "Syncing…" → "Synced". If a conflict arises → notification "1 item needs your review" → Sync & data → resolve.

### F8 — Upgrade
Tap locked "Export PDF" → Upgrade sheet (Pro benefits, price in ETB) → Plans → Checkout (provider per SUBSCRIPTIONS.md) → server verification → entitlements refresh → feature unlocked.

## 4. Screen states checklist (every screen)
Loading (skeleton) · Empty (explanation + CTA) · Error (message + retry + request ID in details) · Offline (cached data + banner; online-only actions disabled with reason) · Locked by plan (badge + upgrade) · Success feedback (snackbar or sheet) · Destructive confirmation · Validation messages inline.

## 5. Responsiveness
Designed at 360×640 dp minimum; tested at 360, 393, 412 widths and font scale 1.0/1.3. Tablets (≥ 600 dp) get two-pane list/detail on Products, Orders, Customers (v1.1 polish; layouts must not break in v1.0).
