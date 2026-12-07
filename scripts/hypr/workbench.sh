#!/usr/bin/env bash
#   ./workbench.sh [-n] [-w N] [-f] [-l LANG] [work | secplus | book [name-substring]]
#
# Opens a work context as a tiled layout on a workspace. With no context, fuzzel
# lists them: "work", "study - security+", and one "book - <name>" per book under
# ~/git/sakuhin (the most recently touched one shows as "book (current) - <name>").
#
#   work     codium on ~/git/work | firefox 'work' profile, 50/50
#   secplus  firefox 'study' profile (its own saved tabs) |
#            nvim on notes.md over zathura on the Dion study guide, both in ~/git/study/cert/secplus, 50/50
#   book     nvim on the text | zathura on the pdf, typst watch as a strip under nvim
#
# The layout is built on the current workspace, and focus goes back to the window
# you were on when it's done. -w N builds it on workspace N instead (it must be
# empty) without switching there; -f follows it. Windows a context already has
# open (codium on ~/git/work, the firefox-work window) are moved in instead of
# being launched a second time (the firefox-study window too).
#
# Why the layout comes out the same every time: each pane after the first is a
# split of an earlier pane, on a fixed side. On the focused workspace dwindle
# splits the active window, so that pane is focused right before each launch and
# any pane can be split. On a workspace that isn't focused (-w) dwindle always
# splits the first window there (use_active_for_splits = false), so every pane
# has to split pane 0 - contexts check $FG and order their panes for that.
# force_split picks the side, split_width_multiplier the axis (0.1 = always side
# by side, 3 = always stacked), default_split_ratio the size. The previous
# dwindle values are restored on exit.
set -uo pipefail

TERMCLASS=workbench.ghostty
SAKUHIN=$HOME/git/sakuhin
WORKDIR=$HOME/git/work
SECPLUS=$HOME/git/study/cert/secplus
SECPLUS_PDF=$SECPLUS/book/Dion_Training_Security_SY0-801_Study_Guide.pdf
BROWSER=${DOTS:-$HOME/git/dots}/scripts/firefox/browser.sh

DRY=0
FG=1 # building on the focused workspace
FOLLOW=0
FORCEWS=
BOOKLANG=es

CTX=
CTXARG=
DESC=
PLAN=() # of US side US pct US reuse-match US command
US=$'\x1f'
SAVED=

say() { printf 'workbench: %s\n' "$*"; }
warn() { printf 'workbench: %s\n' "$*" >&2; }

die() {
    warn "$*"
    command -v notify-send >/dev/null && notify-send -u critical 'workbench' "$*"
    exit 1
}

hdisp() { hyprctl dispatch "$1" >/dev/null 2>&1; }
heval() { hyprctl eval "$1" >/dev/null 2>&1; }
dwindle() { heval "hl.config({ dwindle = { $1 } }) hl.exec_scheduled_prop_refresh_immediately()"; }
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

# pane <pane index to split, - for the first> <first|left|right|top|bottom>
#      <pct of the split pane's area> <jq match to reuse an open window, or ''> <command>
pane() { PLAN+=("$1$US$2$US$3$US$4$US$5"); }

term() { # term <cwd> [command...]
    local cwd=$1
    shift
    local out="ghostty --class=$TERMCLASS --working-directory=$cwd"
    (($#)) && out="$out -e $*"
    printf '%s' "$out"
}

term_quiet() { # same, no cursor: output-only panes
    local cwd=$1
    shift
    local out="ghostty --cursor-opacity=0 --class=$TERMCLASS --working-directory=$cwd"
    (($#)) && out="$out -e $*"
    printf '%s' "$out"
}

# ---------- contexts ----------

books() { # book dirs, most recently touched first
    local d
    for d in "$SAKUHIN"/[0-9][0-9][0-9][0-9]_*/; do
        [ -d "$d" ] || continue
        d=${d%/}
        [ "${d##*/}" = 0000_examples ] && continue
        printf '%s\t%s\n' "$(stat -c %Y "$d")" "$d"
    done | sort -rn | cut -f2
}

book_name() { # 0002_neon_architecture -> neon architecture
    local n=${1##*/}
    n=${n#[0-9][0-9][0-9][0-9]_}
    printf '%s' "${n//_/ }"
}

book_label() { # book_label <dir> <index in books()>
    if (($2 == 0)); then
        printf 'book (current) - %s' "$(book_name "$1")"
    else
        printf 'book - %s' "$(book_name "$1")"
    fi
}

find_book() { # find_book <substring> -> dir
    local d
    while read -r d; do
        case ${d##*/} in *"$1"*)
            printf '%s' "$d"
            return 0
            ;;
        esac
    done < <(books)
    return 1
}

pick() { # fuzzel menu of every context; sets CTX / CTXARG
    local -a dirs=() labels=(work 'study - security+')
    local i choice
    mapfile -t dirs < <(books)
    for i in "${!dirs[@]}"; do labels+=("$(book_label "${dirs[i]}" "$i")"); done

    choice=$(printf '%s\n' "${labels[@]}" | fuzzel --dmenu --prompt 'open: ') || return 1
    [ -n "$choice" ] || return 1
    if [ "$choice" = work ]; then
        CTX=work
        return 0
    fi
    if [ "$choice" = 'study - security+' ]; then
        CTX=secplus
        return 0
    fi
    for i in "${!dirs[@]}"; do
        if [ "$choice" = "${labels[i + 2]}" ]; then
            CTX=book
            CTXARG=${dirs[i]}
            return 0
        fi
    done
    return 1
}

context_book() { # context_book <dir>
    local dir=$1
    DESC="book - $(book_name "$dir")"

    local editfile=book.typ pdf=book.pdf
    local -a watchargs=()
    if [ -f "$dir/assets/text_$BOOKLANG.typ" ]; then
        editfile="assets/text_$BOOKLANG.typ"
        pdf="book_$BOOKLANG.pdf"
        watchargs=(--input "lang=$BOOKLANG")
    fi

    if [ ! -f "$dir/$pdf" ] && ((! DRY)); then
        say "building $dir/$pdf for the first time"
        (cd "$dir" && typst compile book.typ "$pdf" "${watchargs[@]}") || warn "first build failed; zathura may open empty"
    fi

    local reader="zathura $dir/$pdf" editor watch
    editor=$(term "$dir" nvim "$editfile")
    watch=$(term_quiet "$dir" typst watch book.typ "$pdf" "${watchargs[@]}")
    # nvim first, the pdf opens on its right and the strip under it: nothing
    # changes side while it builds, and it all splits pane 0, so -w works too.
    pane - first 0 '' "$editor"
    pane 0 right 50 '' "$reader"
    pane 0 bottom 6 '' "$watch"
}

context_work() {
    [ -d "$WORKDIR" ] || die "no $WORKDIR"
    DESC=work
    pane - first 0 '.class == "codium" and (.title | test("(^| - )work - VSCodium$"))' "codium $WORKDIR"
    pane 0 right 50 '.class == "firefox-work"' "$BROWSER work"
}

context_secplus() {
    [ -d "$SECPLUS" ] || die "no $SECPLUS"
    [ -f "$SECPLUS_PDF" ] || die "no $SECPLUS_PDF"
    DESC='study - security+'
    local editor
    editor=$(term "$SECPLUS" nvim notes.md)
    # every pane splits pane 0 (works with -w too). firefox has to come before
    # the pdf: dwindle only splits a window, so the left|right split must happen
    # while nvim is still the whole right side; zathura then takes its bottom half.
    # zathura remembers the page you stopped on. firefox opens the bare profile,
    # which restores whatever tabs it had.
    pane - first 0 '' "$editor"
    pane 0 left 50 '.class == "firefox-study"' "$BROWSER study"
    pane 0 bottom 50 '' "zathura $SECPLUS_PDF"
}

# ---------- hyprland ----------

# windows as "address pid": a closed window's address can be handed to the next one
all_addrs() { hyprctl clients -j | jq -r '.[] | "\(.address) \(.pid)"'; }
ws_of() { hyprctl clients -j | jq -r --arg a "$1" '.[] | select(.address == $a) | .workspace.id'; }
count_on() { hyprctl clients -j | jq --argjson w "$1" '[.[] | select(.workspace.id == $w)] | length'; }

existing() { # existing <jq match> -> address of an open window matching it
    hyprctl clients -j | jq -r "first(.[] | select($1) | .address) // empty"
}

wait_new() { # wait_new <all_addrs before the launch> [jq match] -> address of the new window
    local before=$1 match=${2:-true} i addr
    for ((i = 0; i < 150; i++)); do
        addr=$(hyprctl clients -j | jq -r ".[] | select($match) | \"\\(.address) \\(.pid)\"" |
            grep -vxF -f <(printf '%s\n' "$before") | head -n1 | cut -d' ' -f1)
        if [ -n "$addr" ]; then
            sleep 0.2
            printf '%s' "$addr"
            return 0
        fi
        sleep 0.15
    done
    return 1
}

getopt_dwindle() {
    hyprctl getoption "dwindle:$1" -j | jq -r 'if has("int") then .int elif has("float") then .float else .bool end'
}

save_dwindle() {
    local o v
    SAVED=
    for o in force_split default_split_ratio split_width_multiplier use_active_for_splits; do
        v=$(getopt_dwindle "$o") || return 1
        SAVED="${SAVED:+$SAVED, }$o = $v"
    done
}

restore() { [ -n "$SAVED" ] && dwindle "$SAVED"; }

build() { # build <ws>
    local wsid=$1 i of side pct match cmd fs mult ratio addr before
    local -a addrs=()
    if ((FG)); then dwindle 'use_active_for_splits = true'; else dwindle 'use_active_for_splits = false'; fi

    for ((i = 0; i < ${#PLAN[@]}; i++)); do
        IFS=$US read -r of side pct match cmd <<<"${PLAN[i]}"

        if ((i > 0)); then
            ((FG || of == 0)) || die "pane $i splits pane $of; a background workspace can only split pane 0"
            [ -n "${addrs[of]:-}" ] || die "pane $i splits pane $of, which never appeared"
            case $side in
                left | top) fs=1 ratio=$(awk -v p="$pct" 'BEGIN{printf "%.4f", 2*p/100}') ;;
                right | bottom) fs=2 ratio=$(awk -v p="$pct" 'BEGIN{printf "%.4f", 2*(100-p)/100}') ;;
                *) die "pane $i: bad side '$side'" ;;
            esac
            case $side in left | right) mult=0.1 ;; *) mult=3.0 ;; esac
            dwindle "force_split = $fs, split_width_multiplier = $mult, default_split_ratio = $ratio"
            ((FG)) && hdisp "hl.dsp.focus({ window = \"address:${addrs[of]}\" })"
        fi

        addr=
        [ -n "$match" ] && addr=$(existing "$match")
        if [ -n "$addr" ]; then
            say "ws $wsid  $side $pct%  reuse $addr  ($cmd)"
            hdisp "hl.dsp.window.move({ workspace = $wsid, follow = false, window = \"address:$addr\" })"
        else
            say "ws $wsid  $side $pct%  $cmd"
            before=$(all_addrs)
            hdisp "hl.dsp.exec_cmd(\"[workspace $wsid silent] $(esc "$cmd")\")"
            addr=$(wait_new "$before" "$match") || {
                warn "pane $((i + 1)) never appeared: $cmd"
                ((i == 0)) && return 1
                continue
            }
            # launchers that hand off to a running instance (codium) skip the exec rule
            [ "$(ws_of "$addr")" = "$wsid" ] ||
                hdisp "hl.dsp.window.move({ workspace = $wsid, follow = false, window = \"address:$addr\" })"
        fi
        addrs[i]=$addr
    done
    return 0
}

usage() { printf 'usage: workbench.sh [-n] [-w N] [-f] [-l LANG] [work | secplus | book [name-substring]]\n'; }

main() {
    while (($#)); do
        case $1 in
            -n | --dry-run)
                DRY=1
                shift
                ;;
            -w | --workspace)
                FORCEWS=${2:-}
                shift 2
                ;;
            -c | --current) # the default now; kept so old binds still work
                shift
                ;;
            -f | --follow)
                FOLLOW=1
                shift
                ;;
            -l | --lang)
                BOOKLANG=${2:-es}
                shift 2
                ;;
            -h | --help)
                usage
                return 0
                ;;
            -*)
                warn "unknown flag: $1"
                usage >&2
                return 2
                ;;
            *) break ;;
        esac
    done

    case ${1:-} in
        '') pick || return 1 ;;
        work) CTX=work ;;
        secplus | sec+ | security+ | study) CTX=secplus ;;
        book)
            CTX=book
            if [ -n "${2:-}" ]; then
                CTXARG=$(find_book "$2") || die "no book matching '$2' under $SAKUHIN"
            else
                CTXARG=$(books | head -n1)
                [ -n "$CTXARG" ] || die "no books under $SAKUHIN"
            fi
            ;;
        *) # bare substring: a book
            CTX=book
            CTXARG=$(find_book "$1") || die "no context or book matching '$1'"
            ;;
    esac

    local active target prev
    active=$(hyprctl activeworkspace -j | jq .id)
    prev=$(hyprctl activewindow -j 2>/dev/null | jq -r '.address // empty')
    target=${FORCEWS:-$active}
    FG=0
    [ "$target" = "$active" ] && FG=1
    if ((!FG)) && (($(count_on "$target") > 0)); then
        die "workspace $target isn't empty; run it from there instead"
    fi

    case $CTX in
        work) context_work ;;
        secplus) context_secplus ;;
        book) context_book "$CTXARG" ;;
    esac
    ((${#PLAN[@]})) || die "nothing to launch"

    if ((DRY)); then
        local entry of side pct match cmd i=0
        for entry in "${PLAN[@]}"; do
            IFS=$US read -r of side pct match cmd <<<"$entry"
            [ -n "$match" ] && [ -n "$(existing "$match")" ] && cmd="(reuse open window) $cmd"
            if [ "$of" = - ]; then
                printf 'ws %-2s  %d  first            %s\n' "$target" "$i" "$cmd"
            else
                printf 'ws %-2s  %d  %-6s %3s%% of %s  %s\n' "$target" "$i" "$side" "$pct" "$of" "$cmd"
            fi
            i=$((i + 1))
        done
        return 0
    fi

    save_dwindle || die "couldn't read the dwindle options"
    trap restore EXIT
    build "$target" || die "$DESC: the first pane never appeared"
    restore

    if ((FOLLOW)); then
        hdisp "hl.dsp.focus({ workspace = $target })"
    elif [ -n "$prev" ]; then
        hdisp "hl.dsp.focus({ window = \"address:$prev\" })"
    fi
    command -v notify-send >/dev/null && notify-send "$DESC" "workspace $target"
}

main "$@"
