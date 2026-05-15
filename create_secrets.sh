#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SECRETS_DIR="$ROOT_DIR/secrets"
LENGTH=32

gen_password() {
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -base64 48 | tr -d '\n' | head -c "$LENGTH"
  else
    tr -dc 'A-Za-z0-9' </dev/urandom | head -c "$LENGTH"
  fi
}

mkdir -p "$SECRETS_DIR"

for name in db_password.txt db_root_password.txt wp_admin_password.txt wp_user_password.txt; do
  target="$SECRETS_DIR/$name"
  if [[ -f "$target" ]]; then
    echo "Skipping existing: $target"
    continue
  fi
  gen_password > "$target"
  chmod 600 "$target"
  echo "Wrote: $target"
done
