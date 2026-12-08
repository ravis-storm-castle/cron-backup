#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PASS=0
FAIL=0

ok() { PASS=$((PASS + 1)); printf 'ok - %s\n' "$1"; }
not_ok() { FAIL=$((FAIL + 1)); printf 'not ok - %s\n' "$1" >&2; }

check_contains() {
  local haystack="$1" needle="$2" label="$3"
  case "$haystack" in
    *"$needle"*) ok "$label" ;;
    *) not_ok "$label" ;;
  esac
}

out="$("$ROOT/bin/cron-backup" --dry-run)"
check_contains "$out" "retain=7" "default config loads"
check_contains "$out" "source=/srv/webhook-payloads" "default source resolves"

cat > "$TMP/backup.toml" <<'EOF'
[backup]
name = "payloads"
source = "/tmp/payloads"
destination = "/tmp/payloads-backup"
retain = 2
lock_file = "/tmp/payloads.lock"
EOF
out="$("$ROOT/bin/cron-backup" --config "$TMP/backup.toml" --dry-run)"
check_contains "$out" "retain=2" "override config loads"
check_contains "$out" "lock=/tmp/payloads.lock" "lock path resolves"

if "$ROOT/bin/cron-backup" --nope >/dev/null 2>&1; then
  not_ok "unknown flag fails"
else
  ok "unknown flag fails"
fi

mkdir -p "$TMP/source" "$TMP/dest"
printf '{"event":"ping"}\n' > "$TMP/source/event.json"
cat > "$TMP/live.toml" <<EOF
[backup]
name = "payloads"
source = "$TMP/source"
destination = "$TMP/dest"
retain = 1
lock_file = "$TMP/payloads.lock"
EOF

"$ROOT/bin/cron-backup" --config "$TMP/live.toml" >/dev/null
count="$(find "$TMP/dest" -maxdepth 1 -type f -name 'payloads-*.tar.gz' | wc -l | tr -d ' ')"
if [ "$count" -eq 1 ]; then
  ok "archive written"
else
  not_ok "archive written"
fi

sleep 1
"$ROOT/bin/cron-backup" --config "$TMP/live.toml" >/dev/null
count="$(find "$TMP/dest" -maxdepth 1 -type f -name 'payloads-*.tar.gz' | wc -l | tr -d ' ')"
if [ "$count" -eq 1 ]; then
  ok "retention keeps one"
else
  not_ok "retention keeps one"
fi

mkdir -p "$TMP/payloads.lock.d"
printf '999999\n' > "$TMP/payloads.lock"
if "$ROOT/bin/cron-backup" --config "$TMP/live.toml" >/dev/null; then
  ok "stale lock cleared"
else
  not_ok "stale lock cleared"
fi

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
