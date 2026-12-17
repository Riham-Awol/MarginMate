# MarginMate — Subscriptions, Entitlements and Payment Compliance

## 1. Design principle

**Entitlements are separate from payments.** The app and API only ask *"is feature X allowed for business B, and what is limit Y?"*. Which provider charged the money (Google Play, Chapa, manual bank transfer, sandbox) is an adapter detail behind `subscriptionService`. Changing provider = adding an adapter, not touching features.

```
Feature code ──► entitlementService.get(businessId) ──► effective plan ──► plan.entitlements (DB JSON)
                                                  ▲
subscriptionService ◄── provider adapters (sandbox | googlePlay | chapa | manual) ◄── webhooks / verification
```

## 2. Plans (initial hypotheses — all values live in the database)

| | Free | Pro | Business |
|---|---|---|---|
| Ethiopia price | ETB 0 | ETB 199 / month | ETB 499 / month |
| International test price | $0 | $3.99 / month | $8.99 / month |
| Businesses per owner | 1 | 1 | 1 (multi-business later) |
| Active products (non-archived) | 30 | Unlimited | Unlimited |
| Product variants (beyond default) | ✗ | ✓ | ✓ |
| Sales, orders, expenses, customers | ✓ | ✓ | ✓ |
| Visible history in app & reports | 30 days | Full | Full |
| Profit summary (dashboard) | ✓ basic | ✓ | ✓ |
| Advanced analytics (trends > 30 d, product profitability, slow movers) | ✗ | ✓ | ✓ |
| PDF & CSV exports | Receipts only | ✓ | ✓ + advanced reports |
| Customer balances & receivables detail | Basic (per-order status) | ✓ | ✓ |
| Low-stock push alerts | In-app only | ✓ | ✓ |
| Offline use | ✓ | ✓ | ✓ |
| Cloud sync | ✓ single device *(recommended, OPEN-1)* | ✓ multi-device | ✓ multi-device |
| Staff members | 0 | 0 | Up to 5 |
| Staff permissions & activity history | ✗ | ✗ | ✓ |
| Inventory locations | 1 | 1 | Multiple (v1.1) |
| Trial | — | 14 days, once per business *(proposal)* | 14 days |

### Entitlements JSON (stored in `subscription_plans.entitlements`)

```json
{
  "maxActiveProducts": 30,
  "maxStaff": 0,
  "maxLocations": 1,
  "maxDevices": 1,
  "historyDays": 30,
  "features": {
    "variants": false,
    "advancedAnalytics": false,
    "exports": false,
    "customerBalances": false,
    "pushAlerts": false,
    "staff": false,
    "staffActivity": false,
    "multiLocation": false
  }
}
```
`null` limit = unlimited.

## 3. Effective entitlement rules

| Subscription status | Effective plan |
|---|---|
| `TRIALING`, `ACTIVE` | Paid plan |
| `GRACE` (payment failed / manual renewal overdue, ≤ 7 days configurable) | Paid plan + in-app warning banner |
| `PAST_DUE` after grace, `EXPIRED`, `CANCELED` after period end | Free |

**Downgrade never deletes data.**
- Products beyond the limit stay visible; the owner chooses which 30 stay active, others become archived-readonly. New sales of archived products are blocked until upgrade or reactivation within the limit.
- History older than 30 days is hidden in the app and reports (still stored, still synced, still counted in balances — balances must always be correct regardless of plan).
- Staff accounts are suspended (not deleted) until upgrade.
- Variants: existing variant products remain sellable; creating new variants is blocked.

**Enforcement points (server):** `requireEntitlement(feature)` middleware on routes; limit checks inside services (product create/unarchive, staff invite); report queries clamp `from` to `today − historyDays`. The client caches `/entitlements` for UX (hide/lock features offline) but the server is authoritative.

## 4. Subscription lifecycle

```
          start trial / checkout success
  (none) ───────────────────────────────► TRIALING / ACTIVE
                                             │  renewal success → ACTIVE (period extended)
                                             │  renewal failed  → GRACE ──(paid)──► ACTIVE
                                             │                    └─(grace ends)─► PAST_DUE → EXPIRED
                                             │  user cancels    → ACTIVE (cancel_at_period_end) → CANCELED at period end
                                             │  restore         → re-link store purchase / re-verify → ACTIVE
```
Every transition writes a `subscription_events` row. A daily job moves expired periods. Webhook handlers are idempotent (unique provider event id) and **always re-verify with the provider API** before granting access.

## 5. Payment providers — compliance research plan (Phase 8 gate)

> Nothing in this section is a confirmed fact about current policy. Each item must be verified against official, current sources (Google Play Console Help, Payments policy, provider merchant agreements) and the findings recorded in `docs/PAYMENTS_RESEARCH.md` **before** any production payment code is written.

### 5.1 Google Play Billing
Questions to verify:
1. Is the developer's country on Google's list of countries where developers can **create a Play Console payments (merchant) profile and receive payouts** for paid apps / in-app products? *(At the time of writing, Ethiopia has historically not been on this list — this must be checked against the live list; it is the most important launch-blocking question.)*
2. If not, which legitimate options exist: registering a legal business entity in an eligible country that the developer genuinely operates; partnering with a company that legitimately publishes the app; or launching without in-app digital purchases.
3. Does the Payments policy require Play Billing for this app's subscriptions (a SaaS tool used inside the app is normally "in-app digital content/services")? Which exceptions or programs (e.g. user choice billing / alternative billing / external offers) exist **for users in Ethiopia** and for the developer's country, and what are their enrollment requirements?
4. Rules on mentioning or linking to purchase options outside the app ("anti-steering"), and on apps that only unlock features bought elsewhere.
5. Tax, local pricing tiers for ETB, and whether ETB is a supported buyer currency.

**We will not**: use a fake address, a third party's identity, or a misleading payments profile; route in-app purchases around Play Billing where the policy forbids it; claim approval we do not have.

### 5.2 Chapa (Ethiopian payment gateway) and other local providers
Verify: merchant onboarding requirements (business licence, TIN), **whether recurring/automatic billing or tokenized card/wallet charges are supported** (if not → manual renewal), supported methods (telebirr, CBE Birr, cards, bank), settlement times, fees, refund API, webhook signing scheme, sandbox availability. Repeat for other candidates (e.g. telebirr direct merchant integration, SantimPay, ArifPay) — only those with official documentation and a legal merchant agreement.

### 5.3 Likely compliant launch options (to confirm by research)

| Option | Description | Trade-off |
|---|---|---|
| **A. Free-only launch** | Ship v1.0 with all plans' limits configurable and no in-app purchase; paid features enabled later. Pilot users get Pro via admin-granted entitlements (`provider = MANUAL`, no payment collected in-app). | Zero compliance risk; validates product before monetisation. **Recommended for internal/closed testing.** |
| B. Google Play Billing | If developer/merchant eligibility exists (directly or via a legitimate entity). | Standard path; Play fees; ETB pricing subject to Play support. |
| C. Eligible alternative billing program | Only where officially available for the user's country and enrolled. | Must follow program UX and reporting rules. |
| D. Manual renewal via local provider | Only if policy permits for this app/category and distribution channel; clearly disclosed "pay for 30 days, renew manually" — no auto-renewal claims. | Must be confirmed against Play policy first; may be suitable for distribution outside Google Play. |

### 5.4 Development sandbox adapter
- `SandboxPaymentAdapter` simulates checkout → pending payment → `/dev/sandbox-payments/:id/complete?result=success|fail` → signed sandbox webhook → entitlement change.
- Enabled only when `PAYMENTS_SANDBOX_ENABLED=true` and `NODE_ENV !== 'production'`; the server refuses to start in production with the sandbox enabled.
- The app shows a visible **"DEVELOPMENT – sandbox payments, no real money"** banner on checkout screens in non-production builds.

### 5.5 Adapter interface

```js
/** @interface PaymentProviderAdapter */
createCheckout({ business, plan, price, user })      // → { checkoutType: 'redirect'|'in_app'|'manual', payload }
verifyPurchase({ business, payload })                 // → normalized { providerRef, status, periodStart, periodEnd, autoRenews }
parseWebhook({ rawBody, headers })                    // → verified normalized event or throws
fetchSubscriptionStatus({ providerRef })              // → authoritative status from provider
cancel({ providerRef })                               // if provider supports it
refund({ providerPaymentRef, amount })                // if provider supports it
```
