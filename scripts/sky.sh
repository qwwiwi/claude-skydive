#!/bin/bash
# Give Skydive one task and print its JSON answer on stdout. Waits while Skydive is busy.
# Usage: sky.sh "task"   |   echo "task" | sky.sh -   |   sky.sh --check
# The task goes to the CLI over stdin (never argv: not visible in ps, cannot switch CLI modes).
# Exit code: the CLI's own exit code (0 = answered). Nothing is logged.
set -euo pipefail

BIN="${SKYDIVE_CLI_BIN:-$HOME/.local/bin/skydive-mac-cli}"
LIMIT="${SKYDIVE_TASK_TIMEOUT:-420}"
PIN="${SKYDIVE_CLI_SHA256_FILE:-$HOME/.local/share/skydive-mac-cli.sha256}"
[ -x "$BIN" ] || { echo "skydive-mac-cli not found, run install.sh first" >&2; exit 1; }

# Refuse a binary that is not the one install.sh built (hash recorded at install time).
if [ -f "$PIN" ]; then
  have="$(shasum -a 256 "$BIN" | awk '{print $1}')"
  [ "$have" = "$(cat "$PIN")" ] || { echo "skydive-mac-cli hash mismatch, re-run install.sh" >&2; exit 1; }
fi

if [ "${1:-}" = "--check" ]; then
  exec "$BIN" --check --json
fi
if [ "${1:-}" = "-" ]; then
  task="$(cat)"
else
  task="${1:-}"
fi
if [ -z "$task" ]; then
  echo "usage: $0 \"task\" | - | --check" >&2
  exit 2
fi

out=""
code=0
for _ in $(seq 1 12); do
  code=0
  # --no-launch: Skydive must already be open, so the CLI never falls back to a global click.
  out="$(printf '%s' "$task" | "$BIN" --json --no-launch --timeout "$LIMIT" -)" || code=$?
  # Retry only a clean «busy, not submitted» refusal; anything else is returned as is.
  if printf '%s' "$out" | python3 -I -c 'import json,sys
d=json.load(sys.stdin)
sys.exit(0 if d.get("kind")=="busy" and not d.get("submitted") else 1)' 2>/dev/null; then
    echo "skydive busy, waiting 15 s" >&2
    sleep 15
    continue
  fi
  break
done
printf '%s\n' "$out"
exit "$code"
