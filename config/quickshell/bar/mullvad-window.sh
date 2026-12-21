#!/usr/bin/env bash
# Where the Mullvad window is on screen, for the bar's click-outside catcher:
#   MONITOR X Y W H   in view; X Y are relative to MONITOR's usable area (past the bar's
#                     reserved zone), which is where the catcher layer's origin sits
#   away              on an ordinary workspace that no monitor shows (you switched away);
#                     the bar then hides it, as if you had clicked outside it
#   (nothing)         hidden on special:mullvad, or Mullvad isn't running

set -uo pipefail

jq -nr --argjson c "$(hyprctl clients -j)" --argjson m "$(hyprctl monitors -j)" '
    first($c[] | select(.class == "mullvad-vpn")) as $w
    | (first($m[] | select(.activeWorkspace.id == $w.workspace.id)) // null) as $mon
    | if $mon != null then
        "\($mon.name) \($w.at[0] - $mon.x - $mon.reserved[0]) \($w.at[1] - $mon.y - $mon.reserved[1]) \($w.size[0]) \($w.size[1])"
      elif ($w.workspace.name | startswith("special:")) then empty
      else "away" end
'
