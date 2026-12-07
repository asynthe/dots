#!/usr/bin/env bash
# Apply the tile the picker chose: stills go through awww (wallpaper.sh),
# videos through mpvpaper (mpvpaper.sh). One entry point for both modes.

set -uo pipefail

f=${1:?usage: commands.sh <absolute path>}

case ${f,,} in
*.mp4 | *.webm | *.mkv | *.mov) exec "${DOTS:-$HOME/git/dots}/scripts/hypr/mpvpaper.sh" --set "$f" ;;
*) exec "${DOTS:-$HOME/git/dots}/scripts/hypr/wallpaper.sh" --set "$f" ;;
esac
