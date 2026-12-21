#!/usr/bin/env bash
# Apply the tile the picker chose: a still, through awww (wallpaper.sh).

set -uo pipefail

f=${1:?usage: commands.sh <absolute path>}

exec "${DOTS:-$HOME/git/dots}/scripts/hypr/wallpaper.sh" --set "$f"
