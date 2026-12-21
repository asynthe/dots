#!/usr/bin/env bash
# Resize a scroll window and centre it: apply.sh CON_ID W H content|outer
#   content: W x H is the app's own area (the 1920x1080 a browser draws in);
#            the border and any title bar are added on top.
#   outer:   W x H is the whole frame, border included ("Fill screen").
# scroll's `resize set` sizes the whole frame, so content sizes add the decoration back.
set -uo pipefail

con=${1:?con id} w=${2:?width} h=${3:?height} kind=${4:-content}

if [[ $kind == content ]]; then
    read -r dw dh < <(scrollmsg -t get_tree | jq -r --argjson c "$con" 'first(.. | objects
        | select(.id? == $c)
        | "\(.rect.width - .window_rect.width) \(.rect.height - .window_rect.height + .deco_rect.height)")')
    w=$((w + ${dw:-0})) h=$((h + ${dh:-0}))
fi

scrollmsg "[con_id=$con] resize set $w $h, move position center" >/dev/null
