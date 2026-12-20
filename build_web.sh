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

# --- stale-client recovery -------------------------------------------------
# A browser that loaded an older deploy can keep a cached copy of
# flutter_bootstrap.js for up to an hour under the hosting cache header, which
# pins it to the old entrypoint no matter how fresh index.html is. Give the
# bootstrap URL the build's own hash as a query so a fresh index.html always
# asks for a URL the browser has never cached.
python3 - <<'PY'
import glob, pathlib, re
entry = sorted(glob.glob('build/web/main.dart.*.js'))
if not entry:
    raise SystemExit('no hashed entrypoint found in build/web')
build_id = re.sub(r'^main\.dart\.|\.js$', '', pathlib.Path(entry[0]).name)
index = pathlib.Path('build/web/index.html')
html = index.read_text(encoding='utf-8')
new, n = re.subn(r'src="flutter_bootstrap\.js[^"]*"',
                 'src="flutter_bootstrap.js?v=%s"' % build_id, html)
if n != 1:
    raise SystemExit('expected exactly one flutter_bootstrap.js tag, found %d' % n)
index.write_text(new, encoding='utf-8')
print('bootstrap pinned to build', build_id)
PY

# Any service worker a visitor still has is a leftover from an older deploy:
# replace it with one that clears its caches, unregisters itself and reloads.
cat > build/web/flutter_service_worker.js <<'JS'
self.addEventListener('install', function () {
  self.skipWaiting();
});

self.addEventListener('activate', function (event) {
  event.waitUntil((async function () {
    try {
      var keys = await caches.keys();
      await Promise.all(keys.map(function (key) { return caches.delete(key); }));
    } catch (e) {}
    try {
      await self.registration.unregister();
    } catch (e) {}
    try {
      var clients = await self.clients.matchAll({ type: 'window' });
      for (var i = 0; i < clients.length; i++) {
        try { clients[i].navigate(clients[i].url); } catch (e) {}
      }
    } catch (e) {}
  })());
});
JS
