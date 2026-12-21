#!/usr/bin/env bash
# Open the window-size dropdown (shell.qml) for the focused window: ALT+Shift+W in scroll.
# Pressing the same key while it is open closes it again.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)

quickshell kill -p "$here" >/dev/null 2>&1 && exit 0

# The focused window, before the menu takes the keyboard. None (an empty workspace): no menu.
con=$(scrollmsg -t get_tree | jq -r 'first(.. | objects
    | select(.focused? == true and (.type == "con" or .type == "floating_con") and .pid? != null)
    | .id) // empty')
[[ -n $con ]] || exit 0

# The workspace's usable area (the output minus the bar and outer gaps): "Fill screen".
ws=$(scrollmsg -t get_workspaces | jq -c 'first(.[] | select(.focused))')
out=$(jq -r '.output' <<<"$ws")
mode=$(scrollmsg -t get_outputs | jq -r --arg o "$out" \
    'first(.[] | select(.name == $o)) | "\(.rect.width) \(.rect.height)"')

export RESIZE_CON=$con RESIZE_OUTPUT=$out
read -r RESIZE_FILL_W RESIZE_FILL_H < <(jq -r '"\(.rect.width) \(.rect.height)"' <<<"$ws")
read -r RESIZE_OUT_W RESIZE_OUT_H <<<"$mode"
export RESIZE_FILL_W RESIZE_FILL_H RESIZE_OUT_W RESIZE_OUT_H

exec quickshell -p "$here"
