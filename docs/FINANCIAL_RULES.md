# MarginMate — Financial Calculation Rules

These rules are normative. The backend `financeService` implements them once; the Dart finance engine mirrors them; shared test vectors in `shared/test-vectors/finance/` prove both agree. Any change to a rule requires updating this document, the vectors and both implementations in the same commit.

## 1. Money representation

| Where | Representation |
|---|---|
| PostgreSQL | `NUMERIC(14,2)` for amounts; `NUMERIC(14,4)` for unit costs (weighted-average cost needs extra precision) |
| Node.js | `Prisma.Decimal` / `decimal.js`; never `Number` for money |
| API JSON | Strings with fixed scale: `"1250.00"`; unit costs `"83.3333"` |
| Flutter / SQLite | `int` minor units (santim, cents) for amounts; unit cost stored as `int` in 1/10,000 of a major unit |
| Display | Formatted per currency & locale, e.g. `ETB 1,250.00` / `Br 1,250.00` (user setting), `$12.50` |

**Rounding.** Round **half away from zero** (`ROUND_HALF_UP` in decimal.js; standard commercial rounding) to the currency's minor unit, at these points only:
1. each line total (`quantity × unit_price`) — exact for integer quantities;
2. each discount allocation (see §3.3);
3. each COGS line (`quantity × unit_cost` from 4 dp → 2 dp);
4. each weighted-average cost recalculation (to 4 dp).

Totals are the **sum of already-rounded lines** — never re-derived from unrounded values. This guarantees that a receipt's lines always add up to its total.

**Currencies.** Every transaction row stores `currency`. MVP rule: a transaction's currency equals the business's currency at the moment of creation. Reports group by currency and never add different currencies together. Changing the business currency does not convert history; reports spanning the change show one section per currency.

## 2. Definitions

For a period *P* (inclusive start, exclusive end, evaluated in the business timezone):

| Term | Definition |
|---|---|
| **Fulfilled sale line** | An order item whose stock was deducted (sale created, or order reached Shipped/Delivered) with `fulfilled_at` in *P*. |
| **Gross sales** | Σ line totals of fulfilled lines (before order-level discount). |
| **Discounts** | Σ line discounts + Σ allocated order discounts of fulfilled lines. |
| **Delivery income** | Σ `delivery_fee_charged` of orders fulfilled in *P* (what the customer pays for delivery). |
| **Returns (revenue reversal)** | Σ net value of returned lines with `returned_at` in *P*. |
| **Revenue** | Gross sales − Discounts + Delivery income − Returns |
| **COGS** | Σ `cogs_amount` of fulfilled lines in *P* − Σ `cogs_reversal` of return lines in *P* |
| **Gross profit** | Revenue − COGS |
| **Direct sale costs** | Σ (`delivery_cost` + `packaging_cost` + `other_direct_cost`) of orders fulfilled in *P* + expenses in *P* whose category kind is `DIRECT` |
| **Contribution** | Gross profit − Direct sale costs |
| **Operating expenses** | Σ expenses in *P* whose category kind is `OPERATING` (not voided) |
| **Net profit (estimate)** | Revenue − COGS − Direct sale costs − Operating expenses = Contribution − Operating expenses |
| **Cash collected** | Σ incoming payments received in *P* − Σ refunds paid in *P* (not voided) |
| **Amount due (order)** | Order total after discounts + delivery fee charged − value of returned lines |
| **Outstanding balance (order)** | Amount due − (allocated payments − allocated refunds) ; floor at 0 for receivables, a negative value is a **credit owed to the customer** and shown separately |
| **Outstanding receivables** | Σ positive outstanding balances of all non-cancelled orders as of the end of *P* |
| **Inventory value** | Σ over variants: `on_hand × avg_unit_cost` (quarantined goods excluded and shown separately) |
| **Number of sales** | Count of orders with ≥ 1 fulfilled line in *P* (sales + delivered/shipped orders) |
| **Average order value** | Revenue from those orders ÷ Number of sales (shown "—" if 0) |

"Allocated operating expenses" in the brief = all operating expenses dated within the period (period-based allocation). The UI shows net profit with the label **"Estimate"** and a tooltip: *"Based on the expenses you've recorded for this period. If some expenses aren't recorded yet, real profit is lower."*

## 3. Sales and orders

### 3.1 Revenue recognition
Revenue and COGS are recognised **when stock is deducted** (fulfilment), regardless of payment:
- Quick sale → at creation.
- Order → at **Shipped**, or at **Delivered** if Shipped was skipped.
- Confirmed/Preparing/Ready orders are *pipeline*, shown as "Active orders", not revenue.

A credit sale (unpaid / partially paid) is full revenue; only the paid part is cash collected.

### 3.2 Cost basis (COGS)
- Costing method: **moving weighted-average cost per variant** (business-wide in MVP).
- On fulfilment the server snapshots `unit_cost_snapshot = variant.avg_unit_cost` (4 dp) onto the order item and stores `cogs_amount = round2(quantity × unit_cost_snapshot)`.
- Editing a product's "purchase cost" later **does not** change past snapshots. Snapshots are immutable.
- Offline: the device computes a provisional snapshot from its local average; the server's value replaces it after sync.
- If stock is negative at fulfilment (allowed offline/backorder), the current average cost is used; if no cost was ever recorded, cost = 0 and the line is flagged `cost_missing` in reports.

### 3.3 Discounts
- Line discount: an amount per line (UI also accepts %; converted to an amount, rounded).
- Order discount: amount (or %) on the whole order, **allocated to lines proportionally to net line value** using the largest-remainder method so allocations sum exactly to the order discount. Needed for per-product profitability.
- Discounts cannot make a line negative.

### 3.4 Delivery and packaging
- `delivery_fee_charged` — charged to the customer → part of amount due and revenue.
- `delivery_cost`, `packaging_cost` — paid by the business for this order → direct costs. They are business costs whether or not the customer is charged.
- These do not also go into expenses. General packaging bulk purchases recorded as expenses use category kind `DIRECT` (if consumed by sales generally) — the UI explains the difference.

### 3.5 Payment status (derived)
| Condition | Status |
|---|---|
| net paid = 0 and amount due > 0 | Unpaid |
| 0 < net paid < amount due | Partially paid |
| net paid ≥ amount due, amount due > 0 | Paid |
| all lines returned and net paid ≤ 0 after refund | Refunded |
| net paid > amount due | Paid + "Customer credit X" badge |

## 4. Inventory purchases vs expenses (no double counting)

- Buying stock is recorded as a **stock purchase** (purchase order, received). It:
  - increases `on_hand`,
  - updates weighted-average cost: `new_avg = round4((old_qty × old_avg + qty × unit_cost) ÷ (old_qty + qty))`; if `old_qty ≤ 0`, `new_avg = unit_cost`,
  - records the cash paid as a **purchase payment** (cash-out), which appears in cash-flow views but **not** in operating expenses.
- The cost reaches profit only through COGS when sold.
- Expense category `Product purchases` has kind `INVENTORY`: it is excluded from operating expenses and net profit. When a user picks it in the Add Expense form, the app suggests "Record as stock purchase instead?" — if they still save it as an expense, it appears in cash-out reports only and a warning "Not counted in profit — add the items to stock to track cost" is shown.
- Initial stock entered during product creation uses the entered purchase cost as its initial average cost and is recorded as an `INITIAL` movement. It is never cash-out (it was bought before using MarginMate). Stock bought now should be entered with **Record purchase** instead, which records the cash paid.
- After a purchase, the variant's default purchase cost becomes the **last unit cost paid** (the form suggests it next time); the average cost is what profit uses.
- Changing a variant's purchase cost in the product form only changes the average cost while the variant has no stock history. Once stock has moved, the average comes only from purchases, so editing the product can never rewrite past costs.

### 4.1 Stock adjustments and stock value (implemented in Phase 4)
- Adjustments (damaged, lost, count correction, found, other) change quantity only. Removals are valued at the current average cost on the movement for audit; they do not change the average.
- Damaged and lost can only remove stock; found can only add. On-hand may never go below zero through an adjustment.
- **Stock value** = Σ (on-hand × average cost) per variant, rounded to 2 dp at the end. Variants with negative on-hand (possible later from offline sales) are **left out** and counted separately so the value is never reduced by a data problem; stock with no cost yet is counted at zero and reported. Quarantined (returned, not resellable) stock is reported separately and is not part of stock value.
- Worked example (test vector `inventory-01`): 10 units at 300.0000 then a purchase of 10 at 360.0000 → average 330.0000, stock value 20 × 330 = **6,600.00**. Then 7 units at 400.0000 → (20 × 330 + 7 × 400) / 27 = 348.148… → **348.1481**.

## 5. Returns and refunds

- A return references original order items. For each returned quantity *q* of line *L*:
  - `revenue_reversal = round2(q × L.net_unit_value)` where net unit value includes allocated discounts (last unit absorbs rounding so a full return reverses exactly the line's value);
  - `cogs_reversal = round2(q × L.unit_cost_snapshot)` (same last-unit rule).
- Returns are dated `returned_at`; reversals hit the period of the return, not of the original sale (past periods stay as reported).
- Goods go to `quarantine`. **Restock** moves them to `on_hand` at the *original snapshot cost* (updating weighted average). **Damaged** writes them off: a `DAMAGED` movement and a **stock loss** amount (`q × snapshot cost`) reported as a direct cost ("Stock losses") so COGS reversal and write-off net to the true loss.
- Damaged/expired stock written off from inventory (not via return) likewise records a stock loss at current average cost.
- Delivery fee charged is not automatically reversed; the user may include it in the refund.
- Refunds are separate `payments` rows with `direction = OUT`, linked to the order/return. A return without a refund on an unpaid order simply reduces amount due.

## 6. Customer balances

```
customer_balance = Σ amount_due(non-cancelled orders) − Σ incoming payments + Σ refunds paid
```
Positive = customer owes the business. Negative = business owes the customer (credit). Payments not yet allocated to an order still reduce the customer balance.

## 7. Cancellation

- Cancelling before fulfilment: release reservations; no revenue was ever recognised. Any payments received become customer credit or are refunded (user choice).
- Cancelling after fulfilment is not allowed — the user must create a return (goods back) or mark items as lost.

## 8. Worked example (becomes test vector `basic-01`)

Business currency ETB. Product "Perfume A": stock-in 10 units at 300.00 → avg 300.0000. Stock-in 10 more at 360.00 → avg 330.0000.

Sale S1 (fulfilled 2026-03-05): 3 × Perfume A @ 500.00, order discount 60.00, delivery fee charged 100.00, delivery cost 80.00, packaging 15.00. Customer pays 800.00 now.

| Item | Value |
|---|---|
| Gross sales | 1,500.00 |
| Discounts | 60.00 |
| Delivery income | 100.00 |
| Revenue | 1,540.00 |
| COGS | 3 × 330.0000 = 990.00 |
| Gross profit | 550.00 |
| Direct costs | 95.00 |
| Contribution | 455.00 |
| Amount due | 1,540.00 |
| Cash collected | 800.00 |
| Outstanding | 740.00 → Partially paid |

March operating expenses: rent 3,000.00 (OPERATING), "Product purchases" 6,600.00 (INVENTORY — excluded).
Net profit (March, only S1) = 455.00 − 3,000.00 = **−2,545.00**.

Return R1 (2026-04-02): 1 unit, restocked. Net unit value = (1,500 − 60) ÷ 3 = 480.00 → revenue reversal 480.00; COGS reversal 330.00. Amount due → 1,060.00; outstanding → 260.00. April revenue −480.00, April COGS −330.00; stock on hand +1 at 330.0000.

## 9. Edge cases that must have tests

- Discount allocation with indivisible remainders (e.g. 100.00 over three equal lines → 33.34/33.33/33.33).
- Full return after partial returns reverses exactly the remaining line value (no 0.01 drift).
- Average cost with existing negative stock.
- Sale with zero-cost product.
- Overpayment → customer credit; then a new order consumes the credit.
- Order cancelled after partial payment.
- Report range crossing a business currency change.
- Period boundaries at midnight Africa/Addis_Ababa (UTC+3) vs UTC.
- Staff user requesting profit fields → stripped.
- Large values: 99,999,999,999.99 totals without overflow (Dart `int` is 64-bit: safe).
