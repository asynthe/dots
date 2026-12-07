#!/usr/bin/env bash
# Gromit-MPX on Hyprland. It runs under XWayland, which can't grab global hotkeys, so
# Hyprland owns the binds (hyprland.lua) and calls this. Its own F9/F8 grabs are off:
# with its window focused they would fire as well and toggle twice.
#   gromit.sh [toggle|clear|visibility|undo|redo|quit]

set -euo pipefail

# The Nix wrapper execs .gromit-mpx-wrapped; argv0 keeps the store path.
running() { pgrep -f '^[^ ]*/\.?gromit-mpx(-wrapped)?( |$)' >/dev/null; }

cmd=${1:-toggle}
case "$cmd" in
    toggle)
        if running; then
            exec gromit-mpx --toggle
        fi
        # Not running: start it already drawing, so one F9 is enough.
        exec uwsm app -- gromit-mpx --active --key none --undo-key none
        ;;
    clear | visibility | undo | redo | quit)
        # Without a running instance these would start a new one instead.
        running || exit 0
        exec gromit-mpx "--$cmd"
        ;;
    *)
        echo "usage: $0 [toggle|clear|visibility|undo|redo|quit]" >&2
        exit 2
        ;;
esac
