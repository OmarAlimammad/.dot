#!/usr/bin/env bash
# Caffeine: keep the screen from dimming, locking and sleeping.
#
# With quickshell running, caffeine is quickshell's: it holds a Wayland idle
# inhibitor and hypridle (still running) waits; quickshell shows the OSD.
# Without quickshell (waybar mode) the old way: stop hypridle / start it again.
#
# usage: caffeine.sh [--toggle] | --enable | --disable | --status | --waybar

osd() { "$HOME/.config/hypr/scripts/osd.sh" show "$1"; }

# "true" / "false" from quickshell; fails when quickshell isn't running
qs_state() { qs ipc call caffeine state 2>/dev/null; }

is_on() {
  local s
  if s=$(qs_state); then [ "$s" = true ]
  else ! pgrep -x hypridle >/dev/null
  fi
}

enable_caffeine() {
  if qs_state >/dev/null; then qs ipc call caffeine set true >/dev/null; return; fi
  if pgrep -x hypridle >/dev/null; then
    pkill -x hypridle
    # Wait (at most 2 s) for it to exit, or waybar redraws too early and
    # still shows caffeine off.
    for _ in $(seq 40); do pgrep -x hypridle >/dev/null || break; sleep 0.05; done
  fi
  osd $'\U000f0176  caffeine on'
}

disable_caffeine() {
  if qs_state >/dev/null; then qs ipc call caffeine set false >/dev/null; return; fi
  if ! pgrep -x hypridle >/dev/null; then
    setsid -f hypridle >/dev/null 2>&1 </dev/null
    sleep 0.1
  fi
  osd $'\U000f0176  caffeine off'
}

# Redraw the controls drawer: waybar (signal 8, see controls.sh) or quickshell.
refresh_bar() {
  pkill -RTMIN+8 -x waybar 2>/dev/null
  qs ipc call bar refresh >/dev/null 2>&1
}

case "${1:---toggle}" in
  --enable)  enable_caffeine; refresh_bar ;;
  --disable) disable_caffeine; refresh_bar ;;
  --status)  if is_on; then echo Active; else echo Inactive; fi ;;
  --waybar)
    if is_on; then
      echo '{"text": "", "alt": "active", "class": "active", "tooltip": "Caffeine Active"}'
    else
      echo '{"text": "", "alt": "inactive", "class": "inactive", "tooltip": "Caffeine Inactive"}'
    fi
    ;;
  --toggle|*)
    if is_on; then disable_caffeine; else enable_caffeine; fi
    refresh_bar
    ;;
esac
