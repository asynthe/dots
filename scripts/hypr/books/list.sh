#!/usr/bin/env bash
# Book list for the books picker, one line per book, tab-separated:
#   <abs path> \t <title> \t <author> \t <cover png or empty> \t <shelf>
# Shelf is the subfolder ("later"), empty for books at the top of the shelf; those
# come first. Covers are page 1 of the PDF, rendered once into the cache (keyed by
# path+mtime+size). Title/author come from titles.tsv when the file is listed
# there, else from the PDF metadata, else from the file name.
#
#   list.sh [shelf dir]      default: $BOOK_DIR or ~/archive/media/book/reading
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${1:-${BOOK_DIR:-$HOME/archive/media/book/reading}}
ROOT=${ROOT%/}
CACHE=${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/books
TITLES=$HERE/titles.tsv
COVER_HEIGHT=900 # px; the grid shows covers at 320px tall, this keeps them sharp on HiDPI

[ -d "$ROOT" ] || exit 0
mkdir -p "$CACHE"

key_of() { printf 'v3 %s' "$(stat -c '%n %Y %s' -- "$1")" | sha1sum | cut -d' ' -f1; } # bump v3 to re-render every cover

# file name (no dir, no extension) -> "title<TAB>author", from titles.tsv
declare -A override=()
if [ -f "$TITLES" ]; then
    while IFS=$'\t' read -r name title author; do
        case "$name" in '' | \#*) continue ;; esac
        override[$name]="$title"$'\t'"${author:-}"
    done <"$TITLES"
fi

mapfile -t books < <(cd -- "$ROOT" && fd --type f -e pdf -e epub . |
    awk -F/ '{ print (NF > 1 ? "1" : "0") "\t" $0 }' | sort | cut -f2-)

# Render missing covers in parallel first.
todo=()
for rel in "${books[@]}"; do
    case "${rel,,}" in *.pdf) ;; *) continue ;; esac
    k=$(key_of "$ROOT/$rel")
    [ -s "$CACHE/$k.png" ] || todo+=("$ROOT/$rel" "$CACHE/$k")
done
if [ ${#todo[@]} -gt 0 ]; then
    printf '%s\0' "${todo[@]}" |
        xargs -0 -n2 -P "$(nproc)" sh -c \
            'pdftoppm -png -singlefile -f 1 -l 1 -scale-to-x -1 -scale-to-y '"$COVER_HEIGHT"' -- "$0" "$1" >/dev/null 2>&1 || exit 0
             # Some PDFs open on the whole wrap-around cover (back | spine | front): keep a
             # front-cover-shaped slice (3:4) from the right edge, which drops the spine.
             wh=$(magick identify -format "%w %h" "$1.png" 2>/dev/null) || exit 0
             set -- "$1" $wh
             [ "$2" -gt "$3" ] && magick "$1.png" -gravity east -crop "$(($3 * 3 / 4))x$3+0+0" +repage "$1.png"
             exit 0' ||
        true
fi

pretty() { # file name -> Title Case words
    local s=${1//_/ }
    s=${s//-/ }
    echo "$s" | awk '{ for (i = 1; i <= NF; i++) $i = toupper(substr($i, 1, 1)) substr($i, 2); print }'
}

# Metadata that is a file name, a typesetting job or a placeholder is not a title.
junk_title() { [[ -z $1 || ${1,,} =~ (\.book|\.indd|\.docx?|\.pdf|\.tex)$|^untitled|^microsoft\ word ]]; }

# Top shelf first, then by title.
for rel in "${books[@]}"; do
    f="$ROOT/$rel"
    base=${rel##*/}
    base=${base%.*}
    shelf=""
    [[ $rel == */* ]] && shelf=${rel%/*}
    k=$(key_of "$f")
    cover=""
    [ -s "$CACHE/$k.png" ] && cover="$CACHE/$k.png"

    if [ -n "${override[$base]:-}" ]; then
        IFS=$'\t' read -r title author <<<"${override[$base]}"
    else
        meta="$CACHE/$k.meta" # pdfinfo once per book; US-separated, since read collapses empty tab fields
        if [ ! -f "$meta" ]; then
            t="" a=""
            case "${rel,,}" in
                *.pdf)
                    info=$(pdfinfo -- "$f" 2>/dev/null)
                    t=$(sed -n 's/^Title: *//p' <<<"$info")
                    a=$(sed -n 's/^Author: *//p' <<<"$info")
                    ;;
            esac
            printf '%s\x1f%s\n' "$t" "$a" >"$meta"
        fi
        IFS=$'\x1f' read -r title author <"$meta"
        junk_title "$title" && title=$(pretty "$base")
        [[ ${author,,} == user || ${author,,} == admin ]] && author=""
    fi
    title=${title//®/}
    title=${title//™/}
    # "A;B;C;" and "A, B, and C" -> "A, B, C"
    author=$(echo "$author" | sed -e 's/^Edited by me, //' -e 's/;$//' -e 's/; */, /g' -e 's/,\? and /, /g' -e 's/ & /, /g')
    printf '%s\t%s\t%s\t%s\t%s\n' "$f" "$title" "$author" "$cover" "$shelf"
done | sort -t$'\t' -k5,5 -k2,2f
