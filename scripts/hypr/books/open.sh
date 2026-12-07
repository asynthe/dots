#!/usr/bin/env bash
# ALT+R: open the books picker, or close it if it is already open.
# Ask quickshell itself (kill exits non-zero when nothing runs); a pgrep for the
# config also matches any shell whose command line happens to contain it.
here=$(cd "$(dirname "$0")" && pwd)
quickshell kill -p "$here" >/dev/null 2>&1 && exit 0
exec quickshell -p "$here"
