#!/usr/bin/env bash
# Show / hide the Mullvad window from the bar's `vpn` label.
#   mullvad-gui.sh MONITOR X EDGE top|bottom
# X is the label's centre and EDGE the bar's inner edge, both in global layout coordinates.
# Shown: a floating window on MONITOR's workspace, just past the bar under (or above) the
# label, with the cursor left where it is. Hidden: stashed on special:mullvad, which is never opened. Closed to the tray, it
# is launched again (the GUI is single-instance) and then shown.

set -uo pipefail

mon=${1:-}
cx=${2:-}
edge=${3:-}
side=${4:-top}
gap=6
margin=8

window() { hyprctl clients -j | jq -c 'first(.[] | select(.class == "mullvad-vpn")) // empty'; }
dispatch() { hyprctl dispatch "$1" >/dev/null; }
target='window = "class:mullvad-vpn"'

w=$(window)
if [ -z "$w" ]; then
    uwsm app -- mullvad-vpn &
    for _ in $(seq 50); do
        w=$(window)
        [ -n "$w" ] && break
        sleep 0.1
    done
    [ -n "$w" ] || exit 1
elif [ "$(jq -r '.workspace.name | startswith("special:")' <<<"$w")" = false ]; then
    dispatch "hl.dsp.window.move({ workspace = \"special:mullvad\", follow = false, $target })"
    exit 0
fi

# Without coordinates (run by hand): show it where it was.
if [ -z "$mon" ] || [ -z "$cx" ] || [ -z "$edge" ]; then
    mon=$(hyprctl monitors -j | jq -r 'first(.[] | select(.focused)).name')
fi
m=$(hyprctl monitors -j | jq -c --arg n "$mon" 'first(.[] | select(.name == $n))')
ws=$(jq -r '.activeWorkspace.id' <<<"$m")
dispatch "hl.dsp.window.move({ workspace = $ws, follow = false, $target })"

if [ -n "$cx" ] && [ -n "$edge" ]; then
    read -r ww wh < <(jq -r '.size | "\(.[0]) \(.[1])"' <<<"$w")
    read -r mx mw < <(jq -r '"\(.x) \(.width)"' <<<"$m")
    x=$((cx - ww / 2))
    # Keep it on this monitor.
    ((x > mx + mw - ww - margin)) && x=$((mx + mw - ww - margin))
    ((x < mx + margin)) && x=$((mx + margin))
    if [ "$side" = bottom ]; then
        y=$((edge - wh - gap))
    else
        y=$((edge + gap))
    fi
    dispatch "hl.dsp.window.move({ x = $x, y = $y, $target })"
fi
# No focus dispatch: it warps the cursor to the window's centre. With follow_mouse the
# window takes focus as soon as the pointer moves onto it.
