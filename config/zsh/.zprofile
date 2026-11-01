# Homebrew's own PATH/MANPATH/HOMEBREW_PREFIX setup -- nix-darwin doesn't
# manage Homebrew's shell env, only its own. Apple Silicon only; there's no
# Intel Mac in this repo to also check /usr/local/bin/brew for.
if [[ "$(uname)" == "Darwin" ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Hand off to Hyprland on tty1. No `exec`: quitting the compositor returns
# here, dropping to this shell instead of logging out.
#
# Pass hyprland.desktop, not hyprland-uwsm.desktop -- the latter's Exec is
# itself `uwsm start ... hyprland.desktop`, so uwsm would end up wrapping uwsm.
#
# Skip inside tmux: a new tmux session/window starts a login shell too,
# and re-sourcing this would re-trigger uwsm start on every new window.
# tty only: a display manager session would source this too.
# `gaming-mode` leaves a flag and quits Hyprland: run the Steam Deck UI, then Hyprland again.
# Hyprland can't take the seat from a background VT, so wait until this tty is in front.
if [[ -z "$TMUX" && $XDG_SESSION_TYPE == tty ]] && uwsm check may-start &>/dev/null; then
    while
        until [[ $(</sys/class/tty/tty0/active) == tty$XDG_VTNR ]]; do sleep 1; done
        uwsm start -e -D Hyprland hyprland.desktop
        [[ $(cat "$XDG_RUNTIME_DIR/session-next" 2>/dev/null) == gaming ]]
    do
        rm -f "$XDG_RUNTIME_DIR/session-next"
        steam-gamescope
    done
fi
