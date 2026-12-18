# MarginMate — Payments Research (started Phase 4)

Status: **research in progress, not a decision.** Searched on 2026-12-18. Nothing here is legal advice. Before charging anyone, check Google's own pages again (they change often) and get local legal and tax advice.

Why this exists: MarginMate plans paid Pro and Business subscriptions (docs/SUBSCRIPTIONS.md). The master prompt requires us to:
- check whether Google Play Billing can actually be used,
- never use a fake foreign address or misleading payment profile,
- never bypass Google Play's billing rules,
- never claim a payment integration is approved without checking.

## 1. Can an Ethiopian developer sell through Google Play?

| Question | What we found | Confidence |
|---|---|---|
| Can a developer in Ethiopia register a Play Console account and publish? | Yes. Google's supported-locations table lists Ethiopia for **developer** registration. Local reporting says this opened in late 2024. | Medium-high. Confirm on Google's live page. |
| Can a developer in Ethiopia create a **merchant (payments) profile** to sell paid apps, in-app products or subscriptions? | **No**, according to the same table: Ethiopia is marked as not supported for **merchant** registration. Local developers report the same limit. | Medium. The cached table may be stale, so confirm before deciding. |
| Can buyers in Ethiopia pay on Google Play? | Not confirmed. Google says buyers must be in a supported location to buy; we did not find a clear list covering Ethiopia. | Low. To check. |

Sources:
- [Play Console Help: supported locations for developer and merchant registration](https://support.google.com/googleplay/android-developer/answer/9306917?hl=en)
- [Shega: Ethiopian developers demand more from Google Console access](https://shega.co/news/ethiopian-developers-demand-more-from-google-console-access)
- [Announcement that Play developer registration opened for Ethiopia](https://x.com/SolomonMKassa/status/1855234982941278433?lang=en)

## 2. What Google Play's rules mean for MarginMate

- A Pro or Business subscription unlocks **digital features inside the app**. Google's Payments policy requires Google Play Billing for that in apps distributed on Play, except under specific programs.
- The alternative-billing and external-link programs Google expanded in 2026 cover the **US, UK and EEA** ("more markets coming soon", per Google). They do **not** cover Ethiopia today. Third-party sources disagree on the fees and dates, so we rely only on the fact that these programs are limited to those regions.
- So **charging Ethiopian users through Telebirr/Chapa inside the Play app would break Play policy today.** Pointing users to a website to pay for in-app features would also break it outside those programs.

Sources:
- [Google Play: The Latest, Q2 2026](https://google.play/the-latest/2026-q2/)
- [RevenueCat: Play billing choice guide](https://www.revenuecat.com/blog/engineering/play-billing-choice) (third-party)
- [itechguides: Play billing alternatives in 2026](https://www.itechguides.com/google-play-billing-alternatives-how-android-developers-can-offer-external-payments-in-2026/) (third-party; fee figures not relied on)

## 3. Local payment providers (for later, if policy allows)

- **Chapa** publishes developer documentation for hosted checkout and direct charges with telebirr, M-Pesa, CBE Birr, ebirr and Enat Bank. It recommends verifying every transaction on the server before giving value. We found no subscription or recurring-billing feature, so we need to ask Chapa. Source: [Chapa developer docs](https://developer.chapa.co), [Initiate payment](https://developer.chapa.co/docs/initiate-payments).
- **Telebirr** (Ethio telecom): we did not find official merchant API documentation in this search. Contact Ethio telecom for merchant onboarding. Source: [Telebirr overview](https://en.wikipedia.org/wiki/Telebirr).
- These could be used for paid plans **only** where Play policy allows it, for example:
  - a version not distributed through Google Play,
  - or if Google extends alternative billing to Ethiopia.

## 4. Options, honestly ranked

1. **Launch free on Google Play (current plan, decided before Phase 2).**
   - The Free plan works fully.
   - Pro and Business are shown as "coming soon" and never charged.
   - No policy risk.
2. **Sell through Google Play Billing using a real legal entity in a merchant-supported country.** Only if the owner genuinely has (or creates) such a business, with a real address, bank account and tax registration. **Never** with a borrowed or fake address; that is explicitly forbidden.
3. **Wait for Google to support merchants in Ethiopia** or extend alternative billing there, then integrate Play Billing (or a local provider under the program rules).
4. **Distribute outside Google Play** (direct APK or another store) with Chapa/Telebirr. This brings its own trust, update and security costs, and needs its own policy and legal review.

## 5. What the code already does (and does not)

- Entitlements are always decided by the server (`GET /businesses/:id/entitlements`). The app never unlocks features by itself.
- The sandbox payment adapter (Phase 8) is **development-only**. The server refuses to start in production with it on.
- No real payment provider is integrated. None is claimed to be approved.

## 6. To check before Phase 8 (subscriptions)

- [ ] Re-read Google's live supported-locations table (merchant column for Ethiopia, and buyer support).
- [ ] Re-read Google Play's Payments policy and the billing-choice program pages for any new markets.
- [ ] Ask Chapa (and Ethio telecom) about recurring billing, settlement, fees and merchant requirements.
- [ ] Owner decides between options 1–4, with legal and tax advice.
