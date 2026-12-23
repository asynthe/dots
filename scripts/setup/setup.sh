#! /usr/bin/env bash
# Set up $HOME from the dots repo, on NixOS, NixOS-WSL or any other Linux.
#
#   setup.sh                          dry run of every section
#   setup.sh --apply                  do it
#   setup.sh --only links,firefox     just those sections (dry run unless --apply)
#
# Sections, in order: dirs links assets firefox theme remotes check
#
# NixOS: the system side comes from the flake; this script only touches $HOME.
# WSL: shell configs only; Firefox and the desktop live on Windows (windows/).
# Other Linux: also writes the Firefox policies the flake would (sudo).
# Gentoo: portage, kernel and tuning are in scripts/gentoo/gentoo.sh.

set -euo pipefail

APPLY=0
ONLY=""
while [ $# -gt 0 ]; do
    case "$1" in
        --apply) APPLY=1 ;;
        --only)
            ONLY="${2:?--only needs a list, e.g. --only links,firefox}"
            shift
            ;;
        --only=*) ONLY="${1#--only=}" ;;
        -h | --help)
            awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"
            exit 0
            ;;
        *)
            echo "unknown argument: $1 (try --help)" >&2
            exit 1
            ;;
    esac
    shift
done

DOTS="${DOTS:-$(cd "$(dirname "$(readlink -f "$0")")/../.." && pwd)}"
NOTES="$HOME/git/notes/notes"
DATA="$HOME/.local/share"
STATE="$HOME/.local/state"
CONF="$HOME/.config"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}"

y='\033[1;33m'
g='\033[0;32m'
b='\033[0;34m'
nc='\033[0m'
run() { if [ $APPLY -eq 1 ]; then "$@"; else echo -e "  ${b}would:${nc} $*"; fi; }
would() { echo -e "  ${b}would:${nc} $*"; }
note() { echo -e "  ${g}[+]${nc} $*"; }
warn() { echo -e "  ${y}[!]${nc} $*"; }

# ── which system ─────────────────────────────────────────────────────────────
# /etc/NIXOS exists on every NixOS install; os-release covers everything else.
# SETUP_OS=gentoo (or nixos) overrides the guess, to dry-run the other path.
if [ -n "${SETUP_OS:-}" ]; then
    OS_ID=$SETUP_OS
else
    OS_ID=$(. /etc/os-release 2>/dev/null && echo "${ID:-linux}" || echo linux)
    [ -e /etc/NIXOS ] && OS_ID=nixos
fi
if [ "$OS_ID" = nixos ]; then
    NIXOS=1
    OS_ID=nixos
else
    NIXOS=0
fi
is_nixos() { [ $NIXOS -eq 1 ]; }

WSL=0
grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null && WSL=1
is_wsl() { [ $WSL -eq 1 ]; }

want() { [ -z "$ONLY" ] || [[ ",$ONLY," == *",$1,"* ]]; }

link() {
    local target="$1" name="$2"
    [ -e "$target" ] || {
        warn "missing: ${target#"$DOTS"/}"
        return 0
    }
    if [ -L "$name" ]; then
        [ "$(readlink -f "$name")" = "$(readlink -f "$target")" ] && return 0
        note "relink $(basename "$name") (was $(readlink "$name"))"
    elif [ -e "$name" ]; then
        warn "$(basename "$name") is a real $([ -d "$name" ] && echo dir || echo file), not a symlink — left alone"
        return 0
    else
        note "$(basename "$name") -> ${target#"$DOTS"/}"
    fi
    run ln -sfn "$target" "$name"
}

# ── dirs: home skeleton, xdg migrations, stray zsh files, user dirs ──────────
sec_dirs() {
    echo "── skeleton"
    # ben/archive/downloads/desktop/vm/wine are the p1 lifecycle tiers.
    local d p tiers=(ben archive downloads desktop vm wine)
    is_wsl && tiers=()
    for d in git "${tiers[@]}" "$DATA" "$STATE" "$CONF" "$CACHE"; do
        case "$d" in /*) p="$d" ;; *) p="$HOME/$d" ;; esac
        [ -d "$p" ] || {
            note "mkdir $p"
            run mkdir -p "$p"
        }
    done

    echo "── xdg migrations$(is_wsl && echo ': skipped on WSL (no xdg env there; tools keep their default dirs)')"
    migrate() {
        is_wsl && return 0
        # $3 = nolink: the app is told where to look (Mixxx: --settings-path in the nix
        # wrapper), so no symlink is left behind in $HOME.
        local old="$1" new="$2" mode="${3:-}"
        [ -e "$old" ] || return 0
        [ -L "$old" ] && return 0
        if [ -e "$new" ]; then
            warn "$new exists, skipping $old"
            return 0
        fi
        note "$old -> $new"
        run mkdir -p "$(dirname "$new")"
        run mv "$old" "$new"
        [ "$mode" = nolink ] || run ln -sfn "$new" "$old"
    }
    migrate "$HOME/.gnupg" "$DATA/gnupg"
    migrate "$HOME/.cargo" "$DATA/cargo"
    migrate "$HOME/.rustup" "$DATA/rustup"
    migrate "$HOME/.android" "$DATA/android"
    migrate "$HOME/.java" "$CONF/java"
    migrate "$HOME/.kube" "$CONF/kube"
    migrate "$HOME/.npm" "$CACHE/npm"
    migrate "$HOME/.yarn" "$DATA/yarn"
    migrate "$HOME/.nv" "$CACHE/nv"
    migrate "$HOME/.expo" "$DATA/expo"
    migrate "$HOME/.hermes" "$DATA/hermes"
    migrate "$HOME/.wine" "$HOME/wine/prefix/default"
    migrate "$HOME/.mixxx" "$CONF/mixxx" nolink

    if [ -d "$DATA/gnupg" ] && [ $APPLY -eq 1 ]; then
        chmod 700 "$DATA/gnupg"
        find "$DATA/gnupg" -type f -exec chmod 600 {} +
        find "$DATA/gnupg" -type d -exec chmod 700 {} +
    fi

    echo "── stray zsh dotfiles"
    local f t
    for f in "$HOME"/.zcompdump* "$HOME"/.zsh_sessions "$HOME"/*.zwc; do
        [ -e "$f" ] || continue
        note "rm $(basename "$f") (regenerated)"
        run rm -rf "$f"
    done
    for f in .zshrc .zprofile .zlogin .zlogout .zsh_history .zhistory; do
        t="$HOME/$f"
        [ -e "$t" ] || [ -L "$t" ] || continue
        if [ -L "$t" ]; then
            note "rm $f (symlink; belongs in \$ZDOTDIR)"
            run rm "$t"
        elif [ -s "$t" ]; then
            warn "$f has content — left alone; fold it into ~/.config/zsh and delete by hand"
        else
            note "rm $f (empty)"
            run rm "$t"
        fi
    done

    # WSL: the repo lives on the Windows side; ~/git/dots points there so every default path works.
    if is_wsl && [ "$DOTS" != "$HOME/git/dots" ]; then
        echo "── dots"
        link "$DOTS" "$HOME/git/dots"
    fi

    is_wsl && return 0
    echo "── user dirs"
    if command -v xdg-user-dirs-update >/dev/null; then
        run xdg-user-dirs-update --force
    else
        warn "xdg-user-dirs-update not on PATH"
    fi
}

# ── links: config/ into ~/.config, plus the odd file elsewhere ───────────────
# A new config/<name> is only linked once its name is in one of these lists.
CONFIGS_CLI=(atuin bash btop direnv fastfetch jj nvim opencode starship tmux yazi zsh)
CONFIGS_GUI=(
    alacritty cava emacs fusion-harness fuzzel ghostty gtk-3.0 gtk-4.0 hypr kitty mako mpd mpv
    ncmpcpp qBittorrent quickshell scroll sioyek uwsm uzdoom wezterm zathura
)

sec_links() {
    echo "── dots symlinks"
    local c f configs=("${CONFIGS_CLI[@]}")
    is_wsl || configs+=("${CONFIGS_GUI[@]}")
    for c in "${configs[@]}"; do
        link "$DOTS/config/$c" "$CONF/$c"
    done

    link "$DOTS/config/zsh/.zshenv" "$HOME/.zshenv"
    [ -L "$HOME/.zshenv" ] || warn ".zshenv is not a symlink into the repo"
    is_wsl && return 0

    if [ -d "$CONF/VSCodium/User" ] || [ $APPLY -eq 0 ]; then
        run mkdir -p "$CONF/VSCodium/User"
        link "$DOTS/config/VSCodium/User/settings.json" "$CONF/VSCodium/User/settings.json"
    fi

    # ES-DE: config from the repo, file by file; gamelists, scraped media and logs
    # stay real in its app data dir (ESDE_APPDATA_DIR, set by the nix wrapper).
    run mkdir -p "$DATA/ES-DE/settings"
    link "$DOTS/config/ES-DE/settings/es_settings.xml" "$DATA/ES-DE/settings/es_settings.xml"
    link "$DOTS/config/ES-DE/custom_systems" "$DATA/ES-DE/custom_systems"

    run mkdir -p "$HOME/.pi/agent" "$HOME/.local/bin"
    link "$HOME/git/fusion-harness/bin/fh" "$HOME/.local/bin/fh"
    link "$DOTS/config/pi/models.json" "$HOME/.pi/agent/models.json"

    link "$NOTES/HOME_STRUCTURE.md" "$HOME/CLAUDE.md"

    # BIOS is linked file by file into real dirs: emulators write nvram beside it,
    # and that belongs in ~/.config, not archive/. Skipped where there is no archive.
    local BIOS="$HOME/archive/roms/bios" n=0 dst
    if [ -d "$BIOS" ]; then
        echo "── emulation"
        run mkdir -p "$DATA/ES-DE" "$CONF/retroarch/system" "$CONF/PCSX2/bios"
        link "$DOTS/config/ES-DE/custom_systems" "$DATA/ES-DE/custom_systems"
        for f in "$BIOS"/* "$BIOS"/pcsx2/bios/*; do
            [ -f "$f" ] || continue
            case "$f" in
                */351ELEC-*.zip) continue ;; # the source pack; neogeo.zip etc. are real bios
                */pcsx2/bios/*.[Nn][Vv][Mm] | */pcsx2/bios/*.[Mm][Ee][Cc]) continue ;;
            esac
            case "$f" in */pcsx2/*) dst="$CONF/PCSX2/bios" ;; *) dst="$CONF/retroarch/system" ;; esac
            [ -e "$dst/$(basename "$f")" ] || [ -L "$dst/$(basename "$f")" ] && continue
            run ln -s "$f" "$dst/$(basename "$f")"
            n=$((n + 1))
        done
        [ $n -eq 0 ] || note "$n bios links"
    fi
}

# ── assets: fonts and icons, kept zipped in the repo ─────────────────────────
# A zip is extracted again only when it changed (sha256 kept in a stamp beside the files).
# Before extracting, the zip's own top-level entries are removed from the target, so a
# file dropped from the zip goes away too and nothing else in the target is touched.
UNPACKED=0
unpack() {
    local zip="$1" dest="$2" stamp sum top
    stamp="$dest/.dots-$(basename "$zip" .zip).sha256"
    [ -f "$zip" ] || { warn "missing: ${zip#"$DOTS"/}"; return 0; }
    command -v unzip >/dev/null || { warn "unzip not installed: ${zip#"$DOTS"/} not extracted"; return 0; }
    sum=$(sha256sum "$zip" | cut -d' ' -f1)
    [ -f "$stamp" ] && [ "$(cat "$stamp")" = "$sum" ] && return 0
    note "$(basename "$zip") -> ${dest/#$HOME/\~}"
    run mkdir -p "$dest"
    while IFS= read -r top; do
        case "$top" in "" | . | ..) continue ;; esac
        if [ -e "$dest/$top" ] || [ -L "$dest/$top" ]; then run rm -rf "${dest:?}/$top"; fi
    done < <(unzip -Z1 "$zip" | cut -d/ -f1 | sort -u)
    run unzip -qo "$zip" -d "$dest"
    if [ $APPLY -eq 1 ]; then printf '%s\n' "$sum" >"$stamp"; else would "record ${stamp/#$HOME/\~}"; fi
    UNPACKED=1
}

sec_assets() {
    echo "── assets"
    # Icons and cursors (rose-pine-hyprcursor: HYPRCURSOR_THEME in hyprland.lua).
    unpack "$DOTS/assets/icons.zip" "$DATA/icons"
    # Fonts (TX-02: terminals and the fontconfig defaults in nix/modules/desktop/fonts.nix).
    UNPACKED=0
    unpack "$DOTS/assets/fonts.zip" "$DATA/fonts/dots"
    if [ $UNPACKED -eq 1 ]; then
        if command -v fc-cache >/dev/null; then run fc-cache -f "$DATA/fonts"; else warn "fc-cache not found"; fi
    fi
}

# ── firefox: profiles, arkenfox check, policies (non-NixOS only) ─────────────
FF="$CONF/mozilla/firefox"
FF_RETIRED=(test)
FF_POLICIES=/etc/firefox/policies/policies.json

# "<name> <user.js> <windows hotkey>" per line; windows/firefox.ps1 reads the same file.
declare -A FF_JS=()
FF_PROFILES=()
while read -r name js _; do
    FF_PROFILES+=("$name")
    FF_JS[$name]=$js
done < <(grep -vE '^[[:space:]]*(#|$)' "$DOTS/config/firefox/profiles.txt")

# Force-installed add-ons, "<id> <slug>" per line. config/firefox/addons.txt is
# the one list; nix/modules/desktop/firefox.nix reads the same file on NixOS.
FF_ADDONS_FILE="$DOTS/config/firefox/addons.txt"
FF_ADDONS=()
if [ -f "$FF_ADDONS_FILE" ]; then
    mapfile -t FF_ADDONS < <(grep -vE '^[[:space:]]*(#|$)' "$FF_ADDONS_FILE")
fi

ff_path() {
    awk -F= -v d="$FF" -v n="$1" '
        function out() { if (name == n && path != "") { print (rel ? d "/" : "") path; found = 1; exit } }
        /^\[/ { out(); name = ""; path = ""; rel = 1 }
        $1 == "Name" { name = $2 } $1 == "Path" { path = $2 } $1 == "IsRelative" { rel = $2 + 0 }
        END { if (!found) out() }' "$FF/profiles.ini"
}

ff_profiles() {
    echo "── firefox profiles"
    local FIREFOX ff_up=0 name prof js marked installed
    FIREFOX=$(command -v firefox || command -v firefox-bin || echo firefox)

    if [ ! -f "$FF/profiles.ini" ]; then
        warn "no firefox profiles.ini — start firefox once, then re-run"
        return 0
    fi
    pgrep -f '/firefox/firefox' >/dev/null 2>&1 && ff_up=1

    for name in "${FF_RETIRED[@]}"; do
        prof=$(ff_path "$name")
        [ -n "$prof" ] || continue
        case "$prof" in
            "$FF"/?*) ;;
            *)
                warn "profile $name lives outside $FF ($prof) — left alone"
                continue
                ;;
        esac
        if [ $ff_up -eq 1 ]; then
            warn "profile $name is retired: close firefox and re-run"
            continue
        fi
        note "retire profile $name: unregister, rm ${prof/#$HOME/\~}"
        if [ $APPLY -eq 1 ]; then
            # Drop its [ProfileN] section and renumber the rest from 0.
            awk -v n="$name" '
                function flush() { if (buf != "" && !(prof && nm == n)) printf "%s", (prof ? "[Profile" i++ "]\n" : "") buf; buf = "" }
                /^\[/ { flush(); prof = ($0 ~ /^\[Profile[0-9]+\]$/); nm = ""; if (prof) next }
                /^Name=/ { nm = substr($0, 6) }
                { buf = buf $0 "\n" }
                END { flush() }' "$FF/profiles.ini" >"$FF/profiles.ini.new"
            mv "$FF/profiles.ini.new" "$FF/profiles.ini"
            rm -rf "${prof:?}"
        else
            would "drop $name from profiles.ini, rm -rf $prof"
        fi
    done

    for name in "${FF_PROFILES[@]}"; do
        js="$DOTS/config/firefox/${FF_JS[$name]}"
        prof=$(ff_path "$name")
        if [ -z "$prof" ]; then
            if [ $ff_up -eq 1 ]; then
                warn "profile $name missing: close firefox and re-run"
                continue
            fi
            prof="$FF/$name"
            note "create profile $name"
            run "$FIREFOX" --headless --CreateProfile "$name $prof"
        fi
        if [ -f "$prof/user.js" ] && [ ! -L "$prof/user.js" ]; then
            if [ $ff_up -eq 1 ]; then
                warn "$name user.js is generated: close firefox and re-run"
                continue
            fi
            note "rm $name user.js (generated; arkenfox is system-wide now), strip its prefs from prefs.js"
            if [ $APPLY -eq 1 ] && [ -f "$prof/prefs.js" ]; then
                sed -nE 's/^user_pref\("([^"]+)".*/user_pref("\1",/p' "$prof/user.js" | sort -u >"$prof/.managed"
                grep -vF -f "$prof/.managed" "$prof/prefs.js" >"$prof/prefs.js.new" || true
                mv "$prof/prefs.js.new" "$prof/prefs.js"
                rm "$prof/.managed"
            fi
            run rm "$prof/user.js"
            [ $APPLY -eq 1 ] || {
                would "ln -sfn $js $prof/user.js"
                continue
            }
        fi
        link "$js" "$prof/user.js"
    done

    marked=$(awk -F= '/^\[/ { n = "" } $1 == "Name" { n = $2 } $1 == "Default" && $2 == 1 { print n }' "$FF/profiles.ini")
    installed=$(awk -F= '/^\[/ { sec = $0 } $1 == "Default" && sec ~ /^\[Install/ { print $2; exit }' "$FF/profiles.ini")
    [ "$marked" = default ] && [ -n "$installed" ] && [ "$installed" != "$(basename "$(ff_path default)")" ] &&
        marked="$installed (install)"
    if [ "$marked" != default ]; then
        if [ $ff_up -eq 1 ]; then
            warn "default profile is '$marked': close firefox and re-run"
        elif [ $APPLY -eq 1 ]; then
            awk '
                /^\[/ { sec = $0 }
                /^Default=/ && sec ~ /^\[Profile/ { next }
                /^Default=/ && sec ~ /^\[Install/ { print "Default=" path; next }
                { print }
                /^Name=default$/ && sec ~ /^\[Profile/ { print "Default=1" }' path="$(basename "$(ff_path default)")" "$FF/profiles.ini" >"$FF/profiles.ini.new"
            mv "$FF/profiles.ini.new" "$FF/profiles.ini"
            [ -f "$FF/installs.ini" ] && sed -i "s|^Default=.*|Default=$(basename "$(ff_path default)")|" "$FF/installs.ini"
            note "default profile: $marked -> default"
        else
            would "make default the default profile (was '$marked')"
        fi
    fi
}

# Report only: arkenfox comes from nixpkgs on NixOS, and from whatever
# autoconfig you installed by hand elsewhere.
ff_arkenfox() {
    echo "── arkenfox"
    local FIREFOX latest="" cfg have pinned found="" d f
    FIREFOX=$(command -v firefox || command -v firefox-bin || echo firefox)
    norm() { echo "${1%.0}"; }
    older() { [ "$1" != "$2" ] && [ "$(printf '%s\n' "$1" "$2" | sort -V | head -1)" = "$1" ]; }
    hdr() { sed -n 's/^\* *version: *\([0-9.]*\).*/\1/p' "$1" | head -1; }

    if command -v curl >/dev/null && command -v jq >/dev/null; then
        latest=$(curl -fsS --max-time 5 https://api.github.com/repos/arkenfox/user.js/releases/latest |
            jq -r '.tag_name // empty' 2>/dev/null) || latest=""
    fi
    [ -n "$latest" ] || warn "couldn't fetch the latest arkenfox release (offline, rate-limited or no curl/jq)"

    if is_nixos; then
        cfg="$(dirname "$(readlink -f "$FIREFOX")")/../lib/firefox/mozilla.cfg"
        have=$([ -f "$cfg" ] && hdr "$cfg" || true)
        pinned=$(nix eval --raw --inputs-from "$DOTS" nixpkgs#arkenfox-userjs.version 2>/dev/null || true)
        if [ -z "$have" ]; then
            warn "arkenfox not found in ${cfg} — is desktop/firefox.nix enabled on this host?"
        else
            note "installed $(norm "$have"), flake.lock pins ${pinned:-?}, upstream ${latest:-?}"
            if [ -n "$pinned" ] && older "$(norm "$have")" "$(norm "$pinned")"; then
                warn "flake.lock has a newer arkenfox — rebuild (nh os switch)"
            elif [ -n "$latest" ] && older "$(norm "${pinned:-$have}")" "$(norm "$latest")"; then
                warn "upstream is ahead — nix flake update, then rebuild (nixpkgs may lag a few days)"
            fi
        fi
        return 0
    fi

    for d in "$(dirname "$(readlink -f "$FIREFOX")")" /usr/lib/firefox /usr/lib64/firefox \
        /usr/lib/firefox-esr /opt/firefox; do
        for f in "$d"/*.cfg; do
            [ -f "$f" ] && grep -q 'arkenfox user.js' "$f" && found=$f && break 2
        done
    done
    if [ -z "$found" ]; then
        warn "arkenfox not installed system-wide (no autoconfig .cfg mentions it)"
        warn "  profiles only get keep.js/clean.js — the arkenfox base is missing"
    else
        have=$(hdr "$found")
        note "installed $(norm "$have") (${found}), upstream ${latest:-?}"
        if [ -n "$latest" ] && older "$(norm "$have")" "$(norm "$latest")"; then
            warn "outdated — replace the arkenfox part of $found with user.js from"
            warn "  https://github.com/arkenfox/user.js/releases/tag/$latest (user_pref -> defaultPref)"
        fi
    fi
}

# Non-NixOS only: NixOS writes the same policies from desktop/firefox.nix.
ff_policies() {
    echo "── firefox policies"
    local json theme
    command -v jq >/dev/null || {
        warn "jq not found — policies skipped"
        return 0
    }
    [ ${#FF_ADDONS[@]} -gt 0 ] || {
        warn "no add-ons read from ${FF_ADDONS_FILE#"$DOTS"/} — policies skipped"
        return 0
    }
    json=$(printf '%s\n' "${FF_ADDONS[@]}" | jq -Rn '{policies: {ExtensionSettings: ([inputs
        | splits(" +") as $f | select($f != "") | $f] | [range(0; length; 2) as $i | {(.[$i]):
        {installation_mode: "force_installed",
         install_url: ("https://addons.mozilla.org/firefox/downloads/latest/" + .[$i+1] + "/latest.xpi")}}]
        | add), SearchEngines: {Default: "DuckDuckGo"}}}')
    note "${#FF_ADDONS[@]} add-ons"

    theme=$(sed -n 's/.*"extensions.activeThemeID", *"\([^"]*\)".*/\1/p' "$DOTS/config/firefox/common.cfg")
    if [ -n "$theme" ] && ! printf '%s\n' "${FF_ADDONS[@]}" | grep -qF "$theme"; then
        warn "common.cfg's theme $theme is not in FF_ADDONS — it would never be installed"
    fi

    if [ -f "$FF_POLICIES" ] && [ "$(jq -S . "$FF_POLICIES")" = "$(jq -S . <<<"$json")" ]; then
        note "$FF_POLICIES is up to date"
        return 0
    fi
    if [ $APPLY -eq 1 ]; then
        sudo mkdir -p "$(dirname "$FF_POLICIES")"
        sudo tee "$FF_POLICIES" <<<"$json" >/dev/null
        note "wrote $FF_POLICIES — restart Firefox to pick it up"
    else
        would "write $FF_POLICIES (sudo)"
        [ -f "$FF_POLICIES" ] && diff <(jq -S . "$FF_POLICIES") <(jq -S . <<<"$json") | sed 's/^/    /' || true
    fi
}

sec_firefox() {
    ff_profiles
    ff_arkenfox
    if is_nixos; then
        note "policies: from nix/modules/desktop/firefox.nix"
    else
        ff_policies
    fi
}

# ── theme: Fluent GTK/icons (OLED black), Nemo, default apps ─────────────────
# Fluent is not in the flake, so this runs on NixOS too.
#   GTK:   vinceliuice/Fluent-gtk-theme  -> ~/.local/share/themes (Fluent-Dark, patched to OLED black)
#   icons: vinceliuice/Fluent-icon-theme -> ~/.local/share/icons  (Fluent-dark)
sec_theme() {
    echo "── theme"
    local themes="$DATA/themes" icons="$DATA/icons" apps="$DATA/applications"
    local gtk="$CACHE/fluent-gtk-theme" codium m

    if is_nixos; then
        codium=$(command -v codium || echo codium)
    else
        codium=$(command -v vscodium || command -v codium || echo /usr/bin/vscodium) # Gentoo: vscodium
    fi

    if [ $APPLY -eq 0 ]; then
        would "clone/pull Fluent-icon-theme + Fluent-gtk-theme into $CACHE, patch to OLED black, install to $themes, $icons"
        would "gsettings: icon-theme Fluent-dark, nemo icon view / thumbnails / sidebar"
        would "write $apps/file-explorer.desktop, $apps/codium-window.desktop (Exec=$codium)"
        would "xdg-mime: video -> mpv, audio -> Celluloid, text/code -> codium-window, folders -> file-explorer"
        return 0
    fi

    mkdir -p "$themes" "$icons" "$apps"
    fetch() {
        if [ -d "$2/.git" ]; then
            git -C "$2" pull --ff-only -q
        else
            rm -rf "$2"
            git clone -q --depth 1 "https://github.com/$1" "$2"
        fi
    }

    fetch vinceliuice/Fluent-icon-theme "$CACHE/fluent-icon-theme"
    (cd "$CACHE/fluent-icon-theme" && bash ./install.sh -d "$icons" >/dev/null)

    # OLED: Fluent's dark greys -> real black (menus/popovers a hair lighter so they
    # still read as raised). A tweak makes install.sh compile the patched sass
    # instead of copying its prebuilt css; solid also drops the translucency.
    [ -d "$gtk/.git" ] && git -C "$gtk" checkout -q -- . # undo the last patch so pull works
    fetch vinceliuice/Fluent-gtk-theme "$gtk"
    sed -i -e 's/#333333/#000000/g' -e 's/#2B2B2B/#000000/g' -e 's/#303030/#0A0A0A/g' \
        -e 's/#3C3C3C/#141414/g' -e 's/#1F1F1F/#000000/g' \
        -e "/variant == 'dark'/ s/return #202020;/return #000000;/" \
        -e "/variant == 'dark'/ s/return #2C2C2C;/return #000000;/" \
        "$gtk/src/_sass/_colors.scss"
    (cd "$gtk" && bash ./install.sh -d "$themes" -c dark --tweaks solid >/dev/null)

    gsettings set org.gnome.desktop.interface icon-theme Fluent-dark

    # Nemo: icon view everywhere (per-folder views ignored), thumbnails for big files
    # too (the default 1 MB limit skips nearly every video), no desktop drawing
    # since quickshell owns the desktop.
    gsettings set org.nemo.preferences default-folder-viewer 'icon-view'
    gsettings set org.nemo.preferences ignore-view-metadata true
    gsettings set org.nemo.preferences thumbnail-limit 34359738368
    gsettings set org.nemo.preferences show-location-entry true
    gsettings set org.nemo.desktop show-desktop-icons false 2>/dev/null || true
    gsettings set org.nemo.window-state start-with-sidebar true
    gsettings set org.nemo.window-state start-with-toolbar true

    # "File Explorer" entry, the default for folders.
    cat >"$apps/file-explorer.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=File Explorer
Icon=system-file-manager
Exec=$HOME/.config/quickshell/desktop/explorer.sh %U
MimeType=inode/directory;
StartupWMClass=nemo
Categories=System;FileManager;
DESKTOP

    # Codium as the opener for files: each file gets its own window instead of a
    # tab in whatever window is already open. Hidden from menus.
    cat >"$apps/codium-window.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=VSCodium (new window)
Icon=vscodium
Exec=$codium --ozone-platform-hint=auto --new-window %F
StartupWMClass=VSCodium
NoDisplay=true
DESKTOP

    # Default apps: video in mpv, audio in Celluloid, text/code in Codium, folders in Explorer.
    for m in video/mp4 video/x-matroska video/webm video/quicktime video/x-msvideo video/mpeg video/ogg; do
        xdg-mime default mpv.desktop "$m"
    done
    for m in audio/mpeg audio/flac audio/ogg audio/x-opus+ogg audio/x-wav audio/mp4 audio/aac; do
        xdg-mime default io.github.celluloid_player.Celluloid.desktop "$m"
    done
    for m in text/plain text/markdown text/x-shellscript text/x-python application/x-shellscript \
        application/json application/xml text/x-csrc text/x-c++src text/css application/toml; do
        xdg-mime default codium-window.desktop "$m"
    done
    xdg-mime default file-explorer.desktop inode/directory

    note "installed: $themes/Fluent-Dark, $icons/Fluent-dark"
}

# ── remotes: every repo under ~/git pushes to both gitlab and github ─────────
# The way bootstrap.sh sets up dots: origin fetches from its current url and
# pushes to every host that has the repo, plus a named remote per host. A host
# is only added if it already has asynthe/<name> (ls-remote answers).
sec_remotes() {
    echo "── remotes"
    local GIT_ROOT repo name h url want have
    case "$(uname -s)" in
        MINGW* | MSYS* | CYGWIN*) GIT_ROOT="$HOME/Desktop/git" ;;
        *) GIT_ROOT="$HOME/git" ;;
    esac
    local HOSTS=(gitlab github)
    # Extend, don't replace: ~/.gitconfig's sshCommand is what picks the key.
    local ssh_cmd
    ssh_cmd="$(git config core.sshCommand || echo ssh) -o BatchMode=yes -o ConnectTimeout=10"

    for repo in "$GIT_ROOT"/*/; do
        repo="${repo%/}"
        [ -e "$repo/.git" ] || continue
        name="$(basename "$repo")"
        if ! git -C "$repo" remote get-url origin &>/dev/null; then
            warn "$name: no origin, skipping"
            continue
        fi

        want=()
        for h in "${HOSTS[@]}"; do
            url="git@$h.com:asynthe/$name.git"
            if GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="$ssh_cmd" git ls-remote --heads "$url" &>/dev/null; then
                want+=("$url")
                if [ "$(git -C "$repo" remote get-url "$h" 2>/dev/null)" != "$url" ]; then
                    note "$name: remote $h -> $url"
                    if git -C "$repo" remote get-url "$h" &>/dev/null; then
                        run git -C "$repo" remote set-url "$h" "$url"
                    else
                        run git -C "$repo" remote add "$h" "$url"
                    fi
                fi
            else
                warn "$name: not on $h"
            fi
        done

        [ ${#want[@]} -gt 0 ] || continue
        have="$(git -C "$repo" config --get-all remote.origin.pushurl | tr '\n' ' ' || true)"
        [ "$have" = "${want[*]} " ] && continue

        note "$name: origin pushes to ${want[*]}"
        run git -C "$repo" config --unset-all remote.origin.pushurl || true
        for url in "${want[@]}"; do
            run git -C "$repo" remote set-url --add --push origin "$url"
        done
    done
}

# ── check: leftovers and dead links ──────────────────────────────────────────
sec_check() {
    echo "── check"
    local f l n
    if ! is_wsl; then
        [ -d "$HOME/Downloads" ] && warn "\$HOME/Downloads still exists (should be downloads)"
        [ -d "$HOME/Desktop" ] && warn "\$HOME/Desktop still exists (should be desktop)"
    fi
    for f in "$HOME"/*; do
        [ -f "$f" ] && [ ! -L "$f" ] && warn "loose file at \$HOME root: $(basename "$f")"
    done
    for l in "$CONF"/* "$CONF"/VSCodium/User/* "$DATA"/icons/* \
        "$FF"/*/user-overrides.js "$FF"/*/user.js; do
        [ -L "$l" ] && [ -e "$l" ] && continue
        [ -L "$l" ] || continue
        case "$(readlink "$l")" in
            "$DOTS"/*)
                note "prune dead link $(basename "$l") -> $(readlink "$l")"
                run rm "$l"
                ;;
            *) warn "broken symlink: ${l/#$HOME/\~} -> $(readlink "$l")" ;;
        esac
    done
    n=$(find "$HOME/git" -maxdepth 2 -name .git -o -maxdepth 2 -name .jj 2>/dev/null | wc -l)
    note "$n repos under ~/git"
    if [ "$OS_ID" = gentoo ]; then
        note "gentoo: portage, kernel and tuning are in scripts/gentoo/gentoo.sh"
    fi
    return 0
}

# ── main ─────────────────────────────────────────────────────────────────────
SECTIONS=(dirs links assets firefox theme remotes check)
if [ -n "$ONLY" ]; then
    for s in ${ONLY//,/ }; do
        [[ " ${SECTIONS[*]} " == *" $s "* ]] || {
            echo "unknown section: $s (have: ${SECTIONS[*]})" >&2
            exit 1
        }
    done
fi

echo -e "── system: ${g}${OS_ID}$(is_wsl && echo ' (WSL)')${nc}$(is_nixos && echo ' (system side comes from the flake)' || echo ' (not NixOS: also doing the system side)')"
# `if`, not `want && sec_x`: bash drops set -e inside a function called from an && list.
for s in "${SECTIONS[@]}"; do
    want "$s" || continue
    if is_wsl && [[ " assets firefox theme remotes " == *" $s "* ]]; then
        echo "── $s: skipped on WSL"
        continue
    fi
    "sec_$s"
done

[ $APPLY -eq 0 ] && echo -e "\n${y}dry run — re-run with --apply${nc}"
exit 0
