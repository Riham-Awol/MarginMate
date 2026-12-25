# Putting MarginMate online

One Vercel project serves both parts at one address:

| Part | Where |
|---|---|
| Web app (`mobile/`, built for the browser) | `https://<project>.vercel.app/` |
| API (`backend/`, run by `api/index.mjs`) | `https://<project>.vercel.app/api/v1` |
| PostgreSQL | Neon, connected to the Vercel project |

Every push to the production branch builds the web app, applies database migrations, adds the reference data
(plans, categories) and goes live. `scripts/vercel-build.sh` does this; `vercel.json` holds the settings.

## First-time setup
1. In PowerShell, make the two secrets. Keep the output private.
   ```powershell
   foreach ($n in 'JWT_ACCESS_SECRET','REFRESH_TOKEN_PEPPER') { $b = New-Object byte[] 48; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); "$n=" + [Convert]::ToBase64String($b) }
   ```
2. Open https://vercel.com/new and import **MarginMate**. Leave the build settings as they are. Under
   **Environment Variables**, paste both lines into the first name box, then **Deploy**.
   This first deployment stops with "Not set up yet", because there is no database.
3. In the project, open **Storage**, create a **Neon** database (Free plan, region **Frankfurt**, next to the API)
   and connect it to the project. This adds `DATABASE_URL` and `DATABASE_URL_UNPOOLED`.
4. Open **Deployments**, then **⋯ → Redeploy** on the latest one. It takes a few minutes.
5. `https://<project>.vercel.app/api/v1/health/ready` should answer `"database":"ok"`.

## On an iPhone
Open the address in **Safari**, tap **Share**, then **Add to Home Screen**. Sign in from the new icon: the
Home Screen app keeps its own sign-in, separate from Safari.

## Android app without the PC
GitHub → Actions → **mobile-ci** → Run workflow, with `https://<project>.vercel.app/api/v1` as the backend URL.

## Limits to know
- **Free plans.** Vercel's free plan is for personal, non-commercial use and includes 4 hours of processing a month,
  shared by all projects in the account. Neon's free plan includes 1 GB per project. Move to paid plans before selling.
- **Email is not set up.** Verification and password-reset codes are only written to the Vercel logs, so a forgotten
  password cannot be reset by the user. Add `EMAIL_TRANSPORT=smtp`, `EMAIL_FROM` and the `SMTP_*` values
  (`backend/.env.example`) and redeploy to send real email.
- **Photos** are stored in the database (`STORAGE_DRIVER=database`), up to 4 MB each.
- **Rate limits** are counted per running server copy, so they are looser than the configured numbers.
- **Preview deployments** use the production database if its variables are enabled for Preview. They never run migrations.
