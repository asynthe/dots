#! /usr/bin/env bash

set -euo pipefail

DOTS="${DOTS:-$HOME/git/dots}"
HTTPS="https://gitlab.com/asynthe/dots.git"
GITLAB="git@gitlab.com:asynthe/dots.git"
GITHUB="git@github.com:asynthe/dots.git"

y='\033[1;33m'
g='\033[0;32m'
r='\033[0;31m'
nc='\033[0m'
note() { echo -e "  ${g}[+]${nc} $*"; }
warn() { echo -e "  ${y}[!]${nc} $*"; }

command -v git >/dev/null || {
    if [ -e /etc/NIXOS ]; then
        echo -e "  ${r}[x]${nc} git not found — try: nix-shell -p git --run 'curl -fsSL ... | bash'"
    else
        echo -e "  ${r}[x]${nc} git not found — install it with the package manager (Gentoo: emerge dev-vcs/git)"
    fi
    exit 1
}

echo "── dots"
mkdir -p "$HOME/git"
if [ -d "$DOTS/.git" ]; then
    git -C "$DOTS" pull --ff-only || warn "pull failed, continuing with what's there"
else
    note "clone -> $DOTS"
    git clone "$HTTPS" "$DOTS"
    git -C "$DOTS" remote set-url origin "$GITLAB"
    git -C "$DOTS" remote set-url --add --push origin "$GITLAB"
    git -C "$DOTS" remote set-url --add --push origin "$GITHUB"
    git -C "$DOTS" remote add gitlab "$GITLAB"
    git -C "$DOTS" remote add github "$GITHUB"
fi

echo "── notes"
if [ ! -d "$HOME/git/notes" ]; then
    warn "\$HOME/git/notes not cloned (ssh only) — \$HOME/CLAUDE.md waits for it"
fi

echo
exec "$DOTS/scripts/setup/setup.sh" "$@"
