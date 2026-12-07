#!/usr/bin/env bash
set -uo pipefail

STATE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/current-wallpaper"
DEFAULT="${DOTS:-$HOME/git/dots}/assets/backgrounds/minimal_dark_dots.jpg"
LOCK_BG="${STATE%/*}/lock-wallpaper"

if [[ ${1:-} == --set ]]; then
    f=${2:?--set needs a file}
    [[ -f $f ]] || exit 1
    awww img "$f" --transition-type fade --transition-duration "${3:-1}" || exit 1
    mkdir -p "${STATE%/*}"
    printf '%s\n' "$f" >"$STATE"
    ln -sfn "$f" "$LOCK_BG"
    exit 0
fi

f=$(cat "$STATE" 2>/dev/null)
[[ -f ${f:-} ]] || f=$DEFAULT
[[ -f $f ]] || exit 0
mkdir -p "${STATE%/*}"
ln -sfn "$f" "$LOCK_BG"

for _ in {1..10}; do
    awww img "$f" --transition-type none && break
    sleep 0.5
done
