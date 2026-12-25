# MarginMate — Development Environment Setup (Windows 11)

All commands are for **Windows PowerShell** (or Windows Terminal → PowerShell). Nothing is assumed to be installed. Each step says what the command does and how to check it worked.

> Where a step needs a newer version than written here, use the current stable/LTS release. When in doubt, run `winget search <name>` to see the exact package ID available to you.

## 0. Before you start

1. **Windows updates** installed, and ~25 GB free disk space (Android SDK + emulator images are large).
2. **Virtualization enabled** (needed for the Android emulator). Check: Task Manager → Performance → CPU → "Virtualization: Enabled". If disabled, enable it in BIOS/UEFI (Intel VT-x / AMD-V).
3. **winget** (Windows Package Manager) is included in Windows 11. Check:
   ```powershell
   winget --version
   ```
   If missing, install "App Installer" from the Microsoft Store.
4. **Developer Mode** — Flutter plugins need symlink support on Windows. This opens the settings page; turn on *Developer Mode*:
   ```powershell
   start ms-settings:developers
   ```

## 1. Git

Installs Git (version control) and Git Bash.
```powershell
winget install --id Git.Git -e --source winget
```
Close and reopen PowerShell (so PATH updates), then configure your identity (stored only on your machine):
```powershell
git --version
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
git config --global core.autocrlf true
```
`core.autocrlf true` converts line endings so files committed from Windows keep Unix line endings in the repository.

## 2. Node.js (backend runtime)

Installs the current **LTS** version of Node.js, which includes `npm`.
```powershell
winget install --id OpenJS.NodeJS.LTS -e --source winget
```
Reopen PowerShell and check:
```powershell
node -v
npm -v
```
If PowerShell blocks `npm` scripts with an *execution policy* error, allow locally created scripts for your user only:
```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

## 3. PostgreSQL (local database)

Choose **one** option.

**Option A — native install (simplest):**
```powershell
winget search PostgreSQL
winget install --id PostgreSQL.PostgreSQL.17 -e --source winget
```
(The first command shows the available IDs; use the newest major version listed.) During installation you set a password for the `postgres` superuser — keep it; you'll put it in `backend/.env` (never in Git). Default port is 5432.

Create a database and a dedicated app user. Open *SQL Shell (psql)* from the Start menu (log in as `postgres`), then run:
```sql
CREATE USER marginmate WITH PASSWORD 'choose-a-local-password';
CREATE DATABASE marginmate_dev OWNER marginmate;
CREATE DATABASE marginmate_test OWNER marginmate;
ALTER USER marginmate CREATEDB;
```
`CREATEDB` lets Prisma create its temporary "shadow" database during migrations.

**Option B — Docker Desktop:** install Docker Desktop (`winget install --id Docker.DockerDesktop -e`), enable WSL 2 when asked, then later we'll provide a `docker-compose.yml` with Postgres in Phase 2.

Check the connection (Option A):
```powershell
& "C:\Program Files\PostgreSQL\17\bin\psql.exe" -U marginmate -d marginmate_dev -h localhost -c "SELECT version();"
```
(Adjust `17` to your installed version.)

## 4. Visual Studio Code (editor)

```powershell
winget install --id Microsoft.VisualStudioCode -e --source winget
```
Recommended extensions (install from the command line after reopening PowerShell):
```powershell
code --install-extension Dart-Code.flutter
code --install-extension Dart-Code.dart-code
code --install-extension Prisma.prisma
code --install-extension dbaeumer.vscode-eslint
code --install-extension esbenp.prettier-vscode
code --install-extension humao.rest-client
```

## 5. Android Studio (Android SDK, emulator, JDK)

Flutter needs the Android SDK and a JDK; Android Studio bundles both.
```powershell
winget install --id Google.AndroidStudio -e --source winget
```
Then open Android Studio once and complete the **Setup Wizard** (Standard install). Afterwards: *More Actions → SDK Manager*:
- **SDK Platforms:** latest stable Android API.
- **SDK Tools:** Android SDK Command-line Tools (latest), Android SDK Build-Tools, Android SDK Platform-Tools, Android Emulator.

Create an emulator: *More Actions → Virtual Device Manager → Create device* → Pixel 4a or similar (small screen is closer to target users' phones) → a recent system image.
Also test on a **real low-end Android phone** when possible (enable *Developer options → USB debugging*).

## 6. Flutter SDK

Clone the stable channel into a folder without spaces (Flutter dislikes spaces and protected folders like `C:\Program Files`):
```powershell
New-Item -ItemType Directory -Force -Path C:\dev | Out-Null
git clone https://github.com/flutter/flutter.git -b stable C:\dev\flutter
```
Add Flutter to your **user** PATH permanently:
```powershell
$old = [Environment]::GetEnvironmentVariable("Path", "User")
[Environment]::SetEnvironmentVariable("Path", "$old;C:\dev\flutter\bin", "User")
```
Close and reopen PowerShell, then:
```powershell
flutter --version
flutter doctor
```
`flutter doctor` lists what is still missing. Accept the Android licenses:
```powershell
flutter doctor --android-licenses
```
Press `y` for each. Run `flutter doctor` again — the **Flutter**, **Android toolchain**, **Android Studio** and **VS Code** lines should show ✓. (The "Visual Studio – develop Windows apps" line can be ignored; we're not building Windows desktop apps.)

## 7. Clone the MarginMate repository

```powershell
cd C:\dev
git clone https://github.com/Riham-Awol/MarginMate.git marginmate
cd marginmate
git switch claude/zealous-meitner-lruyvp
```
(Use your own branch name once we start developing on a feature branch.)

## 8. Environment variables

The backend reads configuration from `backend/.env` (ignored by Git). Copy `backend/.env.example` and fill in values (the full list with comments is in that file):

| Variable | What it is | Where to get it (development) |
|---|---|---|
| `NODE_ENV` | `development` / `test` / `production` | Set to `development` locally |
| `PORT` | API port | `4000` |
| `DATABASE_URL` | Postgres connection string | `postgresql://marginmate:<your-local-password>@localhost:5432/marginmate_dev` |
| `DATABASE_URL_TEST` | Test DB | same with `marginmate_test` |
| `JWT_ACCESS_SECRET` | Signs access tokens | Generate locally (command below) |
| `REFRESH_TOKEN_PEPPER` | Extra secret mixed into refresh-token hashes | Generate locally |
| `CORS_ORIGINS` | Allowed web origins | Empty for mobile-only dev |
| `EMAIL_TRANSPORT` | `console` (prints emails to the terminal) or `smtp` | `console` in dev — no account needed |
| `STORAGE_DRIVER` | Where product photos are stored. Only `local` exists today | `local` — no account needed. Cloud storage (and its keys) arrives in Phase 10 |
| `STORAGE_LOCAL_DIR` | Folder for uploaded photos | `./storage` (inside `backend/`, ignored by Git) |
| `UPLOAD_MAX_BYTES` | Largest photo accepted | Leave unset (5 MB) |
| `PAYMENTS_SANDBOX_ENABLED` | Enables the dev-only sandbox adapter | `true` in dev, never in production |
| `FCM_*` | Firebase credentials | Not needed until the notifications phase |

Generate strong random secrets in PowerShell (run once per secret):
```powershell
[Convert]::ToBase64String((1..48 | ForEach-Object { Get-Random -Minimum 0 -Maximum 256 }) -as [byte[]])
```
Never paste real secrets into chat, documentation or Git.

The Flutter app gets its API URL at build time:
```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1
```
`10.0.2.2` is how the Android **emulator** reaches `localhost` on your PC. For a **real phone**, use USB and `adb reverse` (section 10): debug builds refuse plain HTTP to any other address, including your PC's Wi-Fi address.

## 9. Verification checklist

Run each and confirm:
```powershell
git --version
node -v
npm -v
flutter doctor
```
- [ ] `node -v` prints an LTS version, v22.12 or newer.
- [ ] `psql ... -c "SELECT version();"` connects as `marginmate`.
- [ ] `flutter doctor` shows ✓ for Flutter, Android toolchain, Android Studio.
- [ ] An emulator starts from Android Studio's Device Manager, or a phone appears in `flutter devices`.
- [ ] The repository is cloned and on the development branch.

Once all boxes are ticked, you are ready to run the backend (`backend/README.md`) and the app (section 10).

## 10. Run the Android app

With the backend running in one PowerShell window (`cd C:\dev\marginmate\backend; npm run dev`), open a second window:
```powershell
cd C:\dev\marginmate\mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1
```
- `flutter pub get` downloads the app's packages (first time: a few minutes).
- `flutter run` builds a debug app, installs it on the running emulator and opens it. Press `r` in the window to reload after code changes, `q` to quit.
- Verification and password-reset codes appear in the **backend** window (development email mode).

Real phone: enable *Developer options → USB debugging*, connect by USB, accept the prompt on the phone, then:
```powershell
adb reverse tcp:4000 tcp:4000
flutter run --dart-define=API_BASE_URL=http://localhost:4000/api/v1
```
`adb reverse` makes the phone's `localhost:4000` reach your PC. (`adb` is in `%LOCALAPPDATA%\Android\Sdk\platform-tools`; add that folder to PATH if the command isn't found.)

To try the app without building it, install the APK that CI builds: [TRY_ON_PHONE.md](TRY_ON_PHONE.md).

Run the app's checks:
```powershell
flutter analyze
flutter test
```

## 11. Release signing (needed only before publishing — Phase 10)

Google Play requires every update to be signed with the same upload key. Create it once and **keep it out of Git**:
```powershell
cd C:\dev\marginmate\mobile\android
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
`keytool` ships with Android Studio's JDK (`C:\Program Files\Android\Android Studio\jbr\bin`). It asks for passwords — choose strong ones and store them in a password manager. Then create `mobile\android\key.properties`:
```
storeFile=../upload-keystore.jks
storePassword=<the store password you chose>
keyAlias=upload
keyPassword=<the key password you chose>
```
Both files are ignored by Git (`.gitignore` covers `*.jks` and `key.properties`). Back them up somewhere safe: losing the upload key means asking Google to reset it. Without `key.properties`, release builds are signed with the debug key and must not be uploaded.
