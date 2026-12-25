#!/usr/bin/env bash
# Vercel build: the web app into mobile/build/web, then the production database (docs/DEPLOYMENT.md).
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER_VERSION=3.50.3 # keep in step with .github/workflows/mobile-ci.yml

missing=()
for name in DATABASE_URL JWT_ACCESS_SECRET REFRESH_TOKEN_PEPPER; do
  [ -n "${!name:-}" ] || missing+=("$name")
done
if [ "${VERCEL_ENV:-}" = production ] && [ ${#missing[@]} -gt 0 ]; then
  echo "Not set up yet. Missing: ${missing[*]}"
  echo "Connect a Neon database (Storage tab) and add the secrets (Settings, Environment Variables), then redeploy."
  exit 1
fi

if ! command -v flutter >/dev/null; then
  git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$HOME/flutter"
  export PATH="$HOME/flutter/bin:$PATH"
fi
flutter config --no-analytics >/dev/null

(
  cd mobile
  flutter pub get --enforce-lockfile
  # The API is on the same address as the app, so no other server name is needed.
  flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=/api/v1
)

if [ "${VERCEL_ENV:-}" = production ]; then
  cd backend
  # Migrations need a direct connection: Neon's pooled address does not support their lock.
  export DATABASE_URL="${DATABASE_URL_UNPOOLED:-$DATABASE_URL}"
  npx prisma migrate deploy
  node prisma/seed.js
fi
