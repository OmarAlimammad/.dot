#!/usr/bin/env bash
# Restart quickshell (the bar, OSD, notifications, menus, settings panel).
# It reloads itself when a file changes, so this is rarely needed: for a new
# file it didn't pick up, or after it crashed.
#
# usage: bar.sh [restart]

qs kill >/dev/null 2>&1
pkill -x qs 2>/dev/null
for _ in $(seq 40); do pgrep -x qs >/dev/null || break; sleep 0.05; done

# from home: apps the bar and the menus start inherit this folder
(cd "$HOME" && setsid -f qs >/dev/null 2>&1 </dev/null)
