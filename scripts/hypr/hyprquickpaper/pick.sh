#!/usr/bin/env bash
# Open the wallpaper picker: `image` (stills, applied by awww) or `video`
# (mpvpaper). Pressing the same key while it is already open closes it again,
# (ALT+W stills, ALT+V videos).

set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
mode=${1:-image}
state="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/quickpaper-mode"
mkdir -p "${state%/*}"

open=$(cat "$state" 2>/dev/null || echo "")

if quickshell kill -p "$here" >/dev/null 2>&1; then
    [[ $open == "$mode" ]] && exit 0 # same key again: toggle it shut
    sleep 0.15
fi

printf '%s\n' "$mode" >"$state"
exec quickshell -p "$here"
