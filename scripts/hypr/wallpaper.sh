#!/usr/bin/env bash
# The still wallpaper (awww).
#   wallpaper.sh                     restore the last one (login; no transition)
#   wallpaper.sh --set FILE [SECS]   show FILE with a fade (the ALT W picker)
#   wallpaper.sh --next [SECS]       a random other image from the picker's folder, faded
#                                    (the wallpaper-rotate timer, every 3 min)
set -uo pipefail

STATE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/current-wallpaper"
DEFAULT="${DOTS:-$HOME/git/dots}/assets/backgrounds/minimal_dark_dots.jpg"
LOCK_BG="${STATE%/*}/lock-wallpaper"
# The picker's folder is the rotation's folder: one list of wallpapers, in one place.
PICKER_CFG="${DOTS:-$HOME/git/dots}/scripts/hypr/hyprquickpaper/config.json"
FADE=2 # seconds, --next
# One wallpaper change at a time (timer vs ALT W picker vs login restore). The script
# never starts awww-daemon itself: hyprland.lua starts the only one at login.
LOCK="${XDG_RUNTIME_DIR:-/tmp}/wallpaper.lock"
exec 9>"$LOCK"
if [[ ${1:-} == --next ]]; then
    flock -n 9 || exit 0 # a change is already under way: skip this tick
else
    flock -w 10 9 || exit 1 # a pick or the login restore waits its turn
fi

set_wallpaper() {
    local f=$1 secs=$2
    [[ -f $f ]] || exit 1
    awww img "$f" --transition-type fade --transition-duration "$secs" || exit 1
    mkdir -p "${STATE%/*}"
    printf '%s\n' "$f" >"$STATE"
    ln -sfn "$f" "$LOCK_BG"
    # Every change (ALT W or the timer) starts the 3-minute count again, so a wallpaper you
    # just picked stays its full turn. --no-block: the timer's own service calls this too.
    systemctl --user restart --no-block wallpaper-rotate.timer 2>/dev/null || true
}

case ${1:-} in
    --set)
        set_wallpaper "${2:?--set needs a file}" "${3:-1}"
        exit 0
        ;;
    --next)
        dir=$(jq -r '.wallpaper_path' "$PICKER_CFG" 2>/dev/null)
        [[ -d ${dir:-} ]] || exit 0
        cur=$(cat "$STATE" 2>/dev/null)
        f=$(find "$dir" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) |
            grep -vxF -- "${cur:-/nonexistent}" | shuf -n 1)
        [[ -n $f ]] || exit 0
        set_wallpaper "$f" "${2:-$FADE}"
        exit 0
        ;;
esac

f=$(cat "$STATE" 2>/dev/null)
[[ -f ${f:-} ]] || f=$DEFAULT
[[ -f $f ]] || exit 0
mkdir -p "${STATE%/*}"
ln -sfn "$f" "$LOCK_BG"

for _ in {1..10}; do
    awww img "$f" --transition-type none && break
    sleep 0.5
done
