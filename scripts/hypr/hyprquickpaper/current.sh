#!/usr/bin/env bash
# What is on the background right now, in the mode the picker is in: the state
# file when one was written, otherwise ask awww directly.

set -uo pipefail

cache=${XDG_CACHE_HOME:-$HOME/.cache}/quickshell
mode=$(cat "$cache/quickpaper-mode" 2>/dev/null || echo image)

if [[ $mode == video ]]; then
    cat "$cache/current-video-wallpaper" 2>/dev/null
    exit 0
fi

grep . "$cache/current-wallpaper" 2>/dev/null && exit 0
awww query 2>/dev/null
