#!/usr/bin/env bash
# Run on a trusted local machine with encrypted local disk; do not upload exports.
set -euo pipefail
umask 077
command -v supabase >/dev/null || { echo "Install official Supabase CLI first."; exit 1; }
command -v docker >/dev/null && docker info >/dev/null 2>&1 || { echo "Start Docker Desktop first."; exit 1; }
supabase --version
supabase db dump --help >/dev/null
ref=tcbxscwgorxixlwyiico
read -r -s -p "Paste the Karanta production PostgreSQL session/direct connection URI (hidden): " DB_URL
printf '\n'
case "$DB_URL" in
  postgresql://postgres."$ref":*@*.pooler.supabase.com:5432/postgres*|postgresql://postgres:*@db."$ref".supabase.co:5432/postgres*) ;;
  *) echo "Unexpected project or connection method; stopping."; unset DB_URL; exit 1;;
esac
out="$HOME/Karanta-backups/production-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$out"
chmod 700 "$out"
trap 'unset DB_URL' EXIT
supabase db dump --db-url "$DB_URL" -f "$out/roles.sql" --role-only
supabase db dump --db-url "$DB_URL" -f "$out/schema.sql"
supabase db dump --db-url "$DB_URL" -f "$out/data.sql" --use-copy --data-only
unset DB_URL
for f in roles.sql schema.sql data.sql; do test -s "$out/$f"; done
(cd "$out" && shasum -a 256 roles.sql schema.sql data.sql > SHA256SUMS)
printf 'Export local terminé : %s\nLa restauration isolée et les paramètres Auth/Storage/Functions restent à contrôler.\n' "$out"
