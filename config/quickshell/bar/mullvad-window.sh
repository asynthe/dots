#!/usr/bin/env bash
# Where the Mullvad window is on screen, for the bar's click-outside catcher:
#   MONITOR X Y W H
# X Y are relative to MONITOR's usable area (past the bar's reserved zone), which is
# where the catcher layer's origin sits. Prints nothing when the window is hidden
# (special:mullvad, a workspace not in front) or Mullvad isn't running.

set -uo pipefail

jq -nr --argjson c "$(hyprctl clients -j)" --argjson m "$(hyprctl monitors -j)" '
    first($c[] | select(.class == "mullvad-vpn")) as $w
    | first($m[] | select(.activeWorkspace.id == $w.workspace.id)) as $mon
    | "\($mon.name) \($w.at[0] - $mon.x - $mon.reserved[0]) \($w.at[1] - $mon.y - $mon.reserved[1]) \($w.size[0]) \($w.size[1])"
'
