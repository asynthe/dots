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
# tty only: a display manager session (SteamOS boot entry) sources this too.
if [[ -z "$TMUX" && $XDG_SESSION_TYPE == tty ]] && uwsm check may-start &>/dev/null; then
    uwsm start -e -D Hyprland hyprland.desktop
fi
