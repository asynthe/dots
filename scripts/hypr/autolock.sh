#!/usr/bin/env bash
# Screen lock and the automatic (idle) lock switch, for the bar's lock icon and hypridle.
#
#   autolock.sh lock      lock now (hyprlock via logind, the same path as SUPER+Escape's lock)
#   autolock.sh off|on    pause / resume the automatic lock after idle
#   autolock.sh toggle
#   autolock.sh status    prints "on" or "off"
#   autolock.sh idle      hypridle's 6-minute hook: lock unless paused
#
# Only the idle lock is paused. Locking before sleep and on lid close (hypridle's
# before_sleep_cmd) always happens. The flag lives in $XDG_RUNTIME_DIR, so a reboot or a
# full logout turns the automatic lock back on.
set -euo pipefail

# hypridle's unit has its own short PATH.
PATH="/run/current-system/sw/bin:$PATH"
FLAG="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/autolock-off"

notify() { notify-send -a "screen lock" -t 2500 "Screen lock" "$1" 2>/dev/null || true; }

case "${1:-}" in
    lock) exec loginctl lock-session ;;
    off)
        : >"$FLAG"
        notify "Automatic screen locking disabled"
        ;;
    on)
        rm -f "$FLAG"
        notify "Automatic screen locking enabled"
        ;;
    toggle) if [ -e "$FLAG" ]; then exec "$0" on; else exec "$0" off; fi ;;
    status) if [ -e "$FLAG" ]; then echo off; else echo on; fi ;;
    idle) [ -e "$FLAG" ] || exec loginctl lock-session ;;
    *)
        sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//' >&2
        exit 2
        ;;
esac
