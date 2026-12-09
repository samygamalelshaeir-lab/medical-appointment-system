#!/usr/bin/env bash
# Production web build for the Teblix demo.
# - Firebase web config comes from .env.web (not committed); without the six
#   dart-defines main() throws "Firebase web configuration is missing" and the
#   app never paints.
# - canvaskit and fonts are served from our own hosting (no gstatic).
# - no service worker and content-hashed entrypoints, so a returning visitor
#   never boots a stale bundle.
set -euo pipefail
cd "$(dirname "$0")"
[ -f .env.web ] || { echo "missing .env.web with the Firebase web config" >&2; exit 1; }
# shellcheck disable=SC1091
source .env.web
for v in FIREBASE_API_KEY FIREBASE_APP_ID FIREBASE_MESSAGING_SENDER_ID FIREBASE_PROJECT_ID FIREBASE_AUTH_DOMAIN FIREBASE_STORAGE_BUCKET; do
  [ -n "${!v:-}" ] || { echo "$v is empty in .env.web" >&2; exit 1; }
done
export PATH="/tmp/flutter/bin:$PATH"
flutter build web --release \
  --no-web-resources-cdn \
  --pwa-strategy=none \
  --web-content-hash \
  --dart-define=FIREBASE_API_KEY="$FIREBASE_API_KEY" \
  --dart-define=FIREBASE_APP_ID="$FIREBASE_APP_ID" \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID="$FIREBASE_MESSAGING_SENDER_ID" \
  --dart-define=FIREBASE_PROJECT_ID="$FIREBASE_PROJECT_ID" \
  --dart-define=FIREBASE_AUTH_DOMAIN="$FIREBASE_AUTH_DOMAIN" \
  --dart-define=FIREBASE_STORAGE_BUCKET="$FIREBASE_STORAGE_BUCKET"
