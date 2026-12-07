#!/usr/bin/env bash
# Files the picker offers, relative to the directory they live in, one per line.
# Mode is `video` (mpvpaper) or anything else (stills, awww); the mode file is
# written by pick.sh, and an explicit second argument overrides it.

set -uo pipefail

dir=${1:?usage: list.sh <hyprquickpaper dir> [image|video]}
mode=${2:-$(cat "${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/quickpaper-mode" 2>/dev/null || echo image)}
cfg="$dir/config.json"

if [[ $mode == video ]]; then
    root=$(jq -r '.video_path // .wallpaper_path' "$cfg")
    ext=(-iname "*.mp4" -o -iname "*.webm" -o -iname "*.mkv" -o -iname "*.mov")
else
    root=$(jq -r '.wallpaper_path' "$cfg")
    ext=(-iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png")
fi

root=${root%/}
[[ -d $root ]] || exit 0

find "$root" -type f \( "${ext[@]}" \) -printf '%P\n' | sort -f
