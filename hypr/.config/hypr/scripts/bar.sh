#!/usr/bin/env bash
# Switch between quickshell (bar, OSD, notifications, menus, battery warning)
# and the old setup (waybar + mako + battery.sh), without logging out. The
# other's config is untouched. Caffeine carries over either way.
#
# usage: bar.sh quickshell   stop waybar, mako and battery.sh, start quickshell
#        bar.sh waybar       stop quickshell, start waybar, mako and battery.sh
#        bar.sh restart      restart whichever is running (quickshell reloads
#                            itself on save, so this is rarely needed)

# From home: apps the bar and the menus start inherit this folder.
start() { (cd "$HOME" && setsid -f "$@" >/dev/null 2>&1 </dev/null); }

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
    pkill -f "$HOME/.config/hypr/scripts/battery.sh" 2>/dev/null
    # (a stopped hypridle = caffeine on: quickshell picks that up and restarts it)
    pgrep -x qs >/dev/null || start qs
    ;;
  waybar)
    # caffeine on in quickshell = stop hypridle, the old way
    [ "$(qs ipc call caffeine state 2>/dev/null)" = true ] && pkill -x hypridle
    stop_qs
    pgrep -x waybar >/dev/null || start waybar
    pgrep -x mako >/dev/null || start mako
    pgrep -f "$HOME/.config/hypr/scripts/battery.sh" >/dev/null || start "$HOME/.config/hypr/scripts/battery.sh"
    ;;
  restart)
    if pgrep -x qs >/dev/null; then
      stop_qs; start qs
      # a notification in the gap starts mako (D-Bus activation): let quickshell have them
      sleep 1; pkill -x mako 2>/dev/null
    else stop_waybar; start waybar
    fi
    ;;
  *)
    echo "usage: bar.sh quickshell | waybar | restart" >&2
    exit 1
    ;;
esac
