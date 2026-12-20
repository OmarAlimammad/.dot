#!/usr/bin/env bash
# Switch between quickshell (bar, OSD, notifications) and the old setup
# (waybar + mako), without logging out. The other's config is untouched.
#
# usage: bar.sh quickshell   stop waybar and mako, start quickshell
#        bar.sh waybar       stop quickshell, start waybar and mako
#        bar.sh restart      restart whichever is running (quickshell reloads
#                            itself on save, so this is rarely needed)

start() { setsid -f "$@" >/dev/null 2>&1 </dev/null; }

stop_qs() {
  qs kill >/dev/null 2>&1
  pkill -x qs 2>/dev/null
  for _ in $(seq 40); do pgrep -x qs >/dev/null || return 0; sleep 0.05; done
}

stop_waybar() {
  pkill -x waybar 2>/dev/null
  for _ in $(seq 40); do pgrep -x waybar >/dev/null || return 0; sleep 0.05; done
}

case "${1:-}" in
  quickshell|qs)
    stop_waybar
    # quickshell takes over notifications as soon as mako lets go of them
    pkill -x mako 2>/dev/null
    pgrep -x qs >/dev/null || start qs
    ;;
  waybar)
    stop_qs
    pgrep -x waybar >/dev/null || start waybar
    pgrep -x mako >/dev/null || start mako
    ;;
  restart)
    if pgrep -x qs >/dev/null; then stop_qs; start qs
    else stop_waybar; start waybar
    fi
    ;;
  *)
    echo "usage: bar.sh quickshell | waybar | restart" >&2
    exit 1
    ;;
esac
