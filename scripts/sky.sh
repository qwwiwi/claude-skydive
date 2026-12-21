#!/bin/bash
# Give Skydive one task and print its JSON answer on stdout. Waits while Skydive is busy.
# Usage: sky.sh "task"   |   sky.sh --check
# Exit code: the CLI's own exit code (0 = answered).
set -euo pipefail

BIN="${SKYDIVE_CLI_BIN:-$HOME/.local/bin/skydive-mac-cli}"
LIMIT="${SKYDIVE_TASK_TIMEOUT:-420}"
[ -x "$BIN" ] || { echo "skydive-mac-cli not found, run install.sh first" >&2; exit 1; }

# Portable timeout: macOS has no timeout(1) by default.
run_limited() {
  perl -e 'alarm shift @ARGV; exec @ARGV or die "exec failed: $!"' "$LIMIT" "$@"
}

if [ "${1:-}" = "--check" ]; then
  exec "$BIN" --check --json
fi
if [ $# -lt 1 ] || [ -z "$1" ]; then
  echo "usage: $0 \"task\" | --check" >&2
  exit 2
fi

out=""
code=0
for _ in $(seq 1 12); do
  code=0
  out="$(run_limited "$BIN" --json "$1")" || code=$?
  if printf '%s' "$out" | grep -qE '"kind"[[:space:]]*:[[:space:]]*"busy"'; then
    echo "skydive busy, waiting 15 s" >&2
    sleep 15
    continue
  fi
  break
done
[ "$code" -eq 142 ] && echo "task timed out after ${LIMIT} s" >&2
printf '%s\n' "$out"
exit "$code"
