#!/usr/bin/env bash
# Monitors whose visible workspace (normal or special) holds a real (mode 2) fullscreen window.
jq -n -r --argjson m "$(hyprctl monitors -j)" --argjson c "$(hyprctl clients -j)" '
    $m[] | . as $mon
    | [.activeWorkspace.id, (.specialWorkspace.id // 0)] as $ids
    | select(any($c[]; .fullscreen == 2 and .monitor == $mon.id and (.workspace.id as $w | $ids | index($w) != null)))
    | .name'
