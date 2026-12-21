#!/bin/bash
# Build skydive-mac-cli from source at a pinned commit and install it plus the sky wrapper to ~/.local/bin.
set -euo pipefail

REPO="https://github.com/PallavAg/skydive-mac-cli"
COMMIT="${SKYDIVE_CLI_COMMIT:-77c9baef50f7a3031497bd788f88c7f0a02738ff}"
[[ "$COMMIT" =~ ^[0-9a-f]{40}$ ]] || { echo "SKYDIVE_CLI_COMMIT must be a full 40-char SHA" >&2; exit 1; }
BINDIR="${SKYDIVE_BINDIR:-$HOME/.local/bin}"
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

command -v xcrun >/dev/null || { echo "need Xcode Command Line Tools: xcode-select --install" >&2; exit 1; }

echo "cloning $REPO at $COMMIT"
git clone -q "$REPO" "$WORK/src"
git -C "$WORK/src" checkout -q "$COMMIT"
[ "$(git -C "$WORK/src" rev-parse HEAD)" = "$COMMIT" ] || { echo "checkout does not match $COMMIT" >&2; exit 1; }

# A quick look, not a proof: lines in Sources that could open a network connection or start a process.
echo "lines with URLSession / URL(string / Process( in Sources:"
grep -n -E "URLSession|URL\(string|Process\(" "$WORK/src/Sources/"*.swift || echo "  none"

echo "building"
make -C "$WORK/src" build/skydive-mac-cli >/dev/null
mkdir -p "$BINDIR"
cp "$WORK/src/build/skydive-mac-cli" "$BINDIR/skydive-mac-cli"
cp "$HERE/sky.sh" "$BINDIR/sky"
chmod +x "$BINDIR/sky"
# Record the hash of the binary just built: sky refuses any other binary.
mkdir -p "$HOME/.local/share"
shasum -a 256 "$BINDIR/skydive-mac-cli" | awk '{print $1}' > "$HOME/.local/share/skydive-mac-cli.sha256"
echo "installed $BINDIR/skydive-mac-cli and $BINDIR/sky"

if "$BINDIR/skydive-mac-cli" --check --json; then
  echo "ready"
else
  echo "check failed: see the JSON above (accessibility, a draft in the Skydive field, Skydive not running)" >&2
  exit 1
fi
