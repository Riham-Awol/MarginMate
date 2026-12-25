# Try MarginMate on an Android phone

Mobile CI builds a debug APK, so you don't need Flutter to try the app. You do need the backend running on your PC and a USB cable, because there is no hosted MarginMate server yet.

## How the app reaches the backend

The backend address is fixed when the APK is built. The CI build uses `http://localhost:4000/api/v1`. On a phone, `localhost` is the phone itself, so `adb reverse` forwards that port over USB to your PC.

Your PC's Wi-Fi address (such as `http://192.168.1.20:4000`) does not work: the app refuses plain HTTP to anything except `localhost` and the emulator address. Once the backend is hosted with HTTPS, open **Actions → mobile-ci → Run workflow** and enter its `https://…/api/v1` address. That APK needs no cable or PC.

## 1. Start the backend on your PC

Follow the first-time setup in [backend/README.md](../backend/README.md), including the optional demo account. Then:

```powershell
cd C:\dev\marginmate\backend
npm run dev
```

Check that http://localhost:4000/api/v1/health opens in the PC's browser.

## 2. Download the APK

1. Sign in to GitHub. Artifacts can't be downloaded without signing in.
2. Open **Actions → mobile-ci** and choose the newest successful run.
3. Under **Artifacts**, download `marginmate-debug.apk`. It is kept for 30 days.

## 3. Install it over USB

1. On the phone, open *Settings → About phone* and tap *Build number* seven times. Then turn on *Developer options → USB debugging*.
2. Connect the phone to the PC and accept the prompt on the phone.
3. In a new PowerShell window (`adb` comes with Android Studio, see [DEV_SETUP_WINDOWS.md](DEV_SETUP_WINDOWS.md) section 10):

```powershell
adb devices
adb install "$HOME\Downloads\marginmate-debug.apk"
adb reverse tcp:4000 tcp:4000
```

`adb devices` should list the phone as `device`. Run the `adb reverse` line again whenever you reconnect the cable or restart the phone.

Open MarginMate and sign in with the demo account: `demo@marginmate.local` / `demo-password-123`. You can also create an account; its 6-digit code appears in the backend window.

**Installing a newer APK:** if you see `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, run `adb uninstall com.marginmate.app` and install again. Each CI build is signed with a new temporary debug key. Your products are safe on the backend.

Debug builds are larger and slower than the final app. Don't judge speed from this one.

## 4. Turn on variants

Variants need the Pro plan, and new businesses start on Free. For testing, open *SQL Shell (psql)*, connect to `marginmate_dev` and run the line below. It moves every business in that local database to Pro.

```sql
UPDATE subscriptions SET plan_id = (SELECT id FROM subscription_plans WHERE code = 'PRO') WHERE status = 'ACTIVE';
```

Pull down on the Products list to refresh the plan. Do this only on your development database.

## 5. Checklist

Do the sections in order, because later ones use the products from earlier ones.

**Add a product with a photo and barcode**
- [ ] Products → **Add product** → **Add photo** → **Take photo**. The camera opens and the photo appears in the form.
- [ ] Enter a name, a selling price, *Quantity in stock now* `5` and *Low-stock alert at* `2`.
- [ ] Tap the scan icon beside **Barcode** and scan a real package. The code fills the field.
- [ ] **Save**. The product page shows the photo, the price and 5 in stock.
- [ ] Add a second product with a photo from the gallery and `0` in stock.
- [ ] On the Products tab, scan the first package again with the icon at the top. Its product opens.
- [ ] Scan a different package. The app says no product has that code and offers **Add product** with the code filled in.

**Search and filters**
- [ ] Search by part of a name, then by the barcode. The right product appears each time.
- [ ] Search for nonsense. You see "No products match your search or filters."
- [ ] **Out of stock** shows only the second product. **All** shows both.
- [ ] Open the ⋮ menu → **Categories**, add one, and assign it by editing a product. The category filter then shows only that product.
- [ ] Archive the second product from its ⋮ menu. It leaves **All** and appears under **Archived**. Restore it.

**Variants** (after step 4)
- [ ] Add a product, turn on **This product has variants**, and add `Red / M` and `Red / L` with different prices and stock.
- [ ] The list shows "2 variants" and a price range. The product page shows stock for each variant.
- [ ] Add a third variant from the product page.

**Stock changes** (first product, starting at 5)
- [ ] **Adjust stock** → **Add** `3`, reason *Found*. Stock becomes 8.
- [ ] **Remove** `6`, reason *Damaged*. Stock becomes 2 and the product appears under **Low stock**.
- [ ] **Remove** `10`. The app refuses and stock stays at 2.
- [ ] **Set count** to `4`. Stock becomes 4.
- [ ] **Stock history** lists the opening stock and the three changes that were saved.

**Offline browsing**
- [ ] Unplug the USB cable **and** turn on airplane mode. With the cable in, the app can still reach your PC.
- [ ] The banner says "You're offline. Showing data saved on this phone."
- [ ] Products, search, filters and product pages still work.
- [ ] Close the app fully and reopen it. You are still signed in and the products are there.
- [ ] Try to adjust stock. The app shows a connection error and the stock does not change.
- [ ] Turn off airplane mode, plug in the cable, run `adb reverse tcp:4000 tcp:4000` again and pull down to refresh. Everything loads.

These are expected for now: photos are not saved for offline use, so placeholders may appear; and adding or changing anything needs a connection until sync arrives in Phase 7.

## 6. Report a problem

Note the checklist line, what you saw, and the phone model and Android version. A screenshot helps.
