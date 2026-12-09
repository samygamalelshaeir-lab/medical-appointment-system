#!/usr/bin/env bash
# Production web build for the Teblix demo.
# canvaskit and the fonts are served from our own hosting (no gstatic), so a
# visitor's first load does not depend on a third-party CDN.
set -euo pipefail
export PATH="/tmp/flutter/bin:$PATH"
flutter build web --release --no-web-resources-cdn
