#!/usr/bin/env bash
# Pins Claude Code to Anthropic's latest release (or the version given); rebuild afterwards.
#   claude-update.sh [version]
set -euo pipefail

dots=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
base=https://downloads.claude.ai/claude-code-releases
manifest=$dots/nix/modules/ai/claude-code.json

old=$(sed -n 's/^  "version": "\(.*\)",$/\1/p' "$manifest")
new=${1:-$(curl -fsSL "$base/latest")}
if [ "$old" = "$new" ]; then
    echo "claude-code $old is the latest"
    exit 0
fi
curl -fsSL "$base/$new/manifest.zst.json" -o "$manifest.tmp"
mv "$manifest.tmp" "$manifest"
echo "claude-code $old -> $new"
