# MarginMate — Android app (Flutter)

Offline-first business manager for online sellers and small shops. English and Amharic.

Status: **Phase 4** — accounts, onboarding, products and inventory. Sales and orders (Phase 5),
analytics (Phase 6) and offline sync of changes (Phase 7) come next; their tabs say so and never show sample data.

## What works now
- Create account, sign in, sign out (this phone / all devices), forgot password and reset with a
  6-digit emailed code, email verification with a code, change password, edit profile.
- Staying signed in: the session is restored on start; if the server can't be reached, the app
  opens from data saved on the phone and shows an offline banner.
- Onboarding: business name, what you sell, country → currency → language → business created
  (safe to retry on a bad connection: it never creates two businesses). Pending staff invitations
  appear at the top of onboarding and in More → Invitations.
- Products tab: search by name, SKU or barcode; filter by low / out of stock, archived and category.
  The catalogue is saved on the phone, so browsing and searching work offline.
- Add and edit products: photo (camera or gallery), price, cost per unit, opening stock,
  low-stock alert, SKU, barcode (type it or scan it). Variants such as size or colour on the Pro plan.
- Product page: stock per variant, average cost and margin (owners and managers only), stock history.
- Adjust stock (add, remove, physical count, with a reason), record purchases from suppliers
  (updates average cost, optional payment), stock value. Categories and vendors ("suppliers" in the
  code and API) are managed from the Products and More tabs, or added inside a form.
- Scan a barcode to open a product, or to start a new product with that code.
- Changes (adding a product, adjusting stock…) need a connection for now; the app says so when
  offline. Saving them offline and sending later arrives with sync in Phase 7.
- Home tab: items that are low or out of stock, or a prompt to add your first product. More tab (profile, payment methods, language,
  invitations, password, sign out), English ⇄ Amharic at any time.

## Run it (Windows PowerShell)
Prerequisites: `docs/DEV_SETUP_WINDOWS.md` sections 5–6 (Android Studio, Flutter) and the backend
running (`backend/README.md`).

```powershell
cd C:\dev\marginmate\mobile
flutter pub get
```

Start an emulator from Android Studio → Device Manager, then:
```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1
```
`10.0.2.2` is your PC as seen from the emulator. On a real phone on the same Wi-Fi use your PC's
LAN address (`ipconfig`), e.g. `http://192.168.1.20:4000/api/v1` — debug builds allow plain HTTP
only to `10.0.2.2` and `localhost`, so for a real phone either use `adb reverse`:
```powershell
adb reverse tcp:4000 tcp:4000
flutter run --dart-define=API_BASE_URL=http://localhost:4000/api/v1
```
or put the API behind HTTPS. Release builds are HTTPS-only.

In development the backend prints emails (with their 6-digit codes) in its terminal
(`EMAIL_TRANSPORT=console`).

## Web app (iPhone)
The same app runs in a browser and can be added to an iPhone's Home Screen; hosting is in `docs/DEPLOYMENT.md`.
```powershell
flutter build web --no-web-resources-cdn --dart-define=API_BASE_URL=/api/v1
```
`web/sqlite3.wasm` and `web/drift_worker.js` are release files of the `sqlite3` and `drift` packages. When either
version changes in `pubspec.lock`, replace them from https://github.com/simolus3/sqlite3.dart/releases and
https://github.com/simolus3/drift/releases.

## Tests
```powershell
flutter analyze
flutter test
```
Contract test against a real running backend (creates a throwaway account; use a dev database):
```powershell
$env:MARGINMATE_API_URL = "http://localhost:4000/api/v1"
flutter test --tags contract
Remove-Item Env:MARGINMATE_API_URL
```

## Code generation
Translations live in `lib/core/l10n/app_en.arb` and `app_am.arb`; Dart code is generated into
`lib/core/l10n/generated/` by `flutter gen-l10n` (also runs on `flutter pub get`).
The local database schema is in `lib/core/db/app_database.dart`; after changing it run:
```powershell
dart run build_runner build
```
Generated files are committed so a fresh checkout builds without this step.

## Layout
```
lib/
  app/            app root, providers, language setting
  core/           config, theme, network (ApiClient), auth token storage, local DB, routing, l10n, utils
  features/       auth, onboarding, business, dashboard, shell (tabs), more
  shared/widgets/ reusable UI
test/             unit, widget (whole app against a fake API) and contract tests
```

## Configuration
| `--dart-define` | Default | Meaning |
|---|---|---|
| `API_BASE_URL` | `http://10.0.2.2:4000/api/v1` | Backend URL |
| `APP_VERSION` | `0.1.0` | Shown in More and sent on device registration |

Release signing reads `android/key.properties` (never committed) — see
`docs/DEV_SETUP_WINDOWS.md` → "Release signing". Application id: `com.marginmate.app`.
