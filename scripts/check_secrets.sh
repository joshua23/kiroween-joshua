#!/usr/bin/env bash
# Fails if a tracked file contains something that looks like a secret.
# The publishable key (sb_publishable_...) is public by design and allowed.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
files=$(git ls-files 2>/dev/null || find . -type f -not -path './build/*' -not -path './.dart_tool/*')

check() {
  local pattern="$1" label="$2"
  local hits
  hits=$(echo "$files" | grep -v -E '^scripts/check_secrets\.sh$' | xargs grep -l -E "$pattern" 2>/dev/null || true)
  if [[ -n "$hits" ]]; then
    echo "Possible $label in:"; echo "$hits"; fail=1
  fi
}

check 'sb_secret_[A-Za-z0-9_-]{10,}' 'Supabase secret key'
check 'sk-[A-Za-z0-9]{20,}' 'API key (sk-...)'
check '"role"[[:space:]]*:[[:space:]]*"service_role"' 'service_role JWT payload'
check 'postgres(ql)?://[^:@/]+:[^@/]+@' 'database URL with password'

for f in .env env.json supabase/.env; do
  if echo "$files" | grep -qx "$f"; then echo "$f must not be tracked"; fail=1; fi
done
grep -qx 'env.json' .gitignore || { echo ".gitignore must list env.json"; fail=1; }
grep -qx '.env' .gitignore || { echo ".gitignore must list .env"; fail=1; }
grep -q 'DEEPSEEK_API_KEY=$' .env.example || { echo ".env.example must hold names only"; fail=1; }

if [[ $fail -ne 0 ]]; then echo "Secrets check FAILED"; exit 1; fi
echo "Secrets check passed"
