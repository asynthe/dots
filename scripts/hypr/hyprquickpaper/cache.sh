#!/usr/bin/env bash
# Thumbnails for the mode the picker is opening in. A video gets a frame pulled
# out with ffmpeg and cropped to the same 500x800 tile as the stills, so the one
# QML delegate serves both. The other mode's thumbs are kept: flipping between
# stills and clips must not throw away the other cache.

set -uo pipefail

dir=${1:?usage: cache.sh <hyprquickpaper dir>}
CONFIG="$dir/config.json"

mode=$(cat "${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/quickpaper-mode" 2>/dev/null || echo image)
other=video
[[ $mode == video ]] && other=image

cache_path=$(jq -r '.cache_path' "$CONFIG")
cache_path=${cache_path%/}
cache_batch_size=$(jq -r '.cache_batch_size // 0' "$CONFIG")
root=$(jq -r --arg m "$mode" 'if $m == "video" then (.video_path // .wallpaper_path) else .wallpaper_path end' "$CONFIG")
root=${root%/}

mkdir -p "$cache_path"

echo "Mode: $mode"
echo "Wallpaper path: $root"
echo "Cache path: $cache_path"

TILE=(-resize x800^ -gravity center -extent 500x800 -strip -quality 88)
VIDEO_TILE="scale=500:800:force_original_aspect_ratio=increase,crop=500:800"

thumb_name() { printf '%s.jpg\n' "${1//\//__}"; }

thumb() {
    local src=$1 out=$2

    if [[ $mode != video ]]; then
        magick "$src" "${TILE[@]}" "$out"
        return
    fi

    # 2s in: past the fade most clips open with. A clip shorter than that yields
    # no frame, so fall back to the very first one.
    ffmpeg -nostdin -loglevel error -ss 2 -i "$src" -frames:v 1 -vf "$VIDEO_TILE" -q:v 3 -y "$out"
    [[ -s $out ]] || ffmpeg -nostdin -loglevel error -i "$src" -frames:v 1 -vf "$VIDEO_TILE" -q:v 3 -y "$out"
}

declare -A keep

while read -r rel; do
    [[ -n $rel ]] && keep["$(thumb_name "$rel")"]=1
done < <(bash "$dir/list.sh" "$dir" "$other")

while read -r rel; do
    [ -n "$rel" ] || continue
    name=$(thumb_name "$rel")
    keep["$name"]=1
    out="$cache_path/$name"

    if [[ -f "$out" ]]; then
        continue
    fi

    echo "Generating thumbnail for $rel"
    thumb "$root/$rel" "$out" &

    if ((cache_batch_size > 0)); then
        while (($(jobs -rp | wc -l) >= cache_batch_size)); do
            wait -n
        done
    fi
done < <(bash "$dir/list.sh" "$dir" "$mode")

wait

((${#keep[@]} > 0)) || exit 0

for f in "$cache_path"/*.jpg; do
    [ -e "$f" ] || continue
    name=$(basename "$f")
    if [[ -z ${keep["$name"]:-} ]]; then
        echo "Removing stale thumbnail $name"
        rm -f "$f"
    fi
done

echo "Thumbnail generation complete."
