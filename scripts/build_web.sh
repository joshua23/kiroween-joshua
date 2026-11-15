#!/usr/bin/env bash
# Builds the release web app. Reads SUPABASE_URL and SUPABASE_ANON_KEY
# (publishable key) from env.json if present; otherwise builds offline-only.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
if [[ -f env.json ]]; then
  flutter build web --release --dart-define-from-file=env.json
else
  echo "env.json not found: building offline-only (no Supabase)."
  flutter build web --release
fi
test -f build/web/index.html && test -f build/web/main.dart.js
echo "Build OK: build/web"
