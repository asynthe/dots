#!/usr/bin/env bash
# Copilot key: toggle the Hermes Desktop scratchpad (one window on
# special:copilot, always fullscreen). Relaunches it if closed.
#   copilot-key.sh           toggle (bound to F13 / SUPER+Grave)
#   copilot-key.sh --spawn   make sure it exists, hidden (hyprland.start)
set -euo pipefail

CLASS="hermes"       # Hermes Desktop's Wayland app_id
CMD="hermes-desktop" # installed by sys.hermes.desktop (nix/modules/ai/hermes.nix)
# Keep it SDR: without Wayland color management Chromium can't ask Hyprland for
# HDR, so render.cm_auto_hdr never flips the monitor's mode (which blanks it).
ARGS="--disable-features=WaylandWpColorManagerV1 --force-color-profile=srgb"
WS="copilot"
MAP_TIMEOUT_S=20     # Electron cold start is slow

# keyd command() runs as root (gentoo.sh): hop back into the user's session.
if [ "$(id -u)" -eq 0 ]; then
    export XDG_RUNTIME_DIR="/run/user/1000"
    sig=$(ls -t "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -1)
    exec runuser -u meow -- env XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
        HYPRLAND_INSTANCE_SIGNATURE="$sig" "$0" "$@"
fi

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/copilot-toggle.lock"
flock -w 5 9 || exit 1

dispatch() { hyprctl dispatch "$1" >/dev/null; }
window() { hyprctl clients -j | jq -c --arg c "$CLASS" '[.[] | select(.class==$c)] | first // empty'; }
shown() { hyprctl monitors -j | jq -e --arg w "special:$WS" 'any(.[]; .specialWorkspace.name == $w)' >/dev/null; }

win=$(window)
if [ -z "$win" ]; then
    command -v "$CMD" >/dev/null || { notify-send "Copilot key" "$CMD not installed (sys.hermes.desktop)" 2>/dev/null; exit 1; }
    # Only spawn when no instance is still starting up: a press during login
    # would otherwise open a second one before the first has mapped. A timestamp,
    # not pgrep -f, which matches any shell or editor mentioning the name.
    stamp="${XDG_RUNTIME_DIR:-/tmp}/copilot-spawned"
    if [ -z "$(find "$stamp" -newermt "-${MAP_TIMEOUT_S} seconds" 2>/dev/null)" ]; then
        touch "$stamp"
        dispatch "hl.dsp.exec_cmd('[workspace special:$WS silent] $CMD $ARGS')"
    fi
    for _ in $(seq 1 $((MAP_TIMEOUT_S * 10))); do
        win=$(window)
        [ -n "$win" ] && break
        sleep 0.1
    done
    [ -n "$win" ] || exit 1
fi

addr=$(jq -r .address <<<"$win")
if [ "$(jq -r .workspace.name <<<"$win")" != "special:$WS" ]; then
    dispatch "hl.dsp.window.move({ window = 'address:$addr', workspace = 'special:$WS', follow = false })"
fi
# Pin fullscreen while still hidden, so it never shows inset (special-workspace
# gaps) and then jumps; only when needed, so a normal toggle dispatches nothing extra.
if [ "$(jq -r '"\(.floating) \(.fullscreen)"' <<<"$win")" != "false 2" ]; then
    dispatch "hl.dsp.window.float({ action = 'disable', window = 'address:$addr' })"
    dispatch "hl.dsp.window.fullscreen_state({ internal = 2, client = 2, action = 'set', window = 'address:$addr' })"
fi

if [ "${1:-}" = "--spawn" ]; then
    # Autostart must leave it hidden, even if the silent spawn surfaced it.
    if shown; then dispatch "hl.dsp.workspace.toggle_special('$WS')"; fi
else
    dispatch "hl.dsp.workspace.toggle_special('$WS')"
fi
