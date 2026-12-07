#!/usr/bin/env bash
# 1 while a Steam game runs; download/install helpers (shader replay, installscripts) are short-lived.
for pid in $(pgrep -f "SteamLaunch AppId=" 2>/dev/null); do
    age=$(ps -o etimes= -p "$pid" 2>/dev/null | tr -d ' ')
    if [ -n "$age" ] && [ "$age" -ge 15 ]; then
        echo 1
        exit 0
    fi
done
echo 0
