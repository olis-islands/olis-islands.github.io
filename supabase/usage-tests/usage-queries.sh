#!/usr/bin/env bash
# Runs docs/usage-queries.sql on the seed data in a rolled-back transaction and compares with usage-queries.expected.
# Needs the local stack (npx supabase start). Update the expected file with: ./usage-queries.sh --update
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
db="$(docker ps --filter 'name=supabase_db_' --format '{{.Names}}' | head -n 1)"
[ -n "$db" ] || { echo "Local database is not running. Run: npx supabase start" >&2; exit 2; }

out="$(
  { echo "begin; set local app.today = '2026-12-03';"; cat "$here/usage-queries.seed.sql" "$here/../../docs/usage-queries.sql"; echo "rollback;"; } |
    docker exec -i "$db" psql -X -q -v ON_ERROR_STOP=1 -U postgres -d postgres -A -F '|' -P footer=off
)"

if [ "${1:-}" = "--update" ]; then printf '%s\n' "$out" > "$here/usage-queries.expected"; echo "updated"; exit 0; fi
diff <(printf '%s\n' "$out") "$here/usage-queries.expected" && echo "usage queries: output matches"
