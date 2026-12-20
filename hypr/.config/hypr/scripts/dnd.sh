#!/usr/bin/env bash
# Toggle do-not-disturb. With quickshell running it owns notifications and
# DND (Notifs.qml; it shows the OSD itself); otherwise mako's do-not-disturb
# mode (defined in mako's config). The OSD stays visible in DND either way.
#
# usage: dnd.sh [--toggle]   toggle DND and refresh the bar
#        dnd.sh --waybar     JSON for waybar's custom/dnd module

# "true" / "false" from quickshell; fails when quickshell isn't running
qs_dnd() { qs ipc call notifs dnd 2>/dev/null; }

is_on() {
  local s
  if s=$(qs_dnd); then [ "$s" = true ]
  else makoctl mode | grep -qx do-not-disturb
  fi
}

osd() { "$HOME/.config/hypr/scripts/osd.sh" show "$1"; }

case "${1:---toggle}" in
  --waybar)
    if is_on; then
      echo '{"text": "󰂛", "alt": "on", "class": "on", "tooltip": "Do not disturb: on"}'
    else
      echo '{"text": "󰂚", "alt": "off", "class": "off", "tooltip": "Do not disturb: off"}'
    fi
    ;;
  --toggle|*)
    if qs_dnd >/dev/null; then
      qs ipc call notifs toggleDnd >/dev/null
    elif is_on; then
      makoctl mode -r do-not-disturb >/dev/null
      osd $'\U000f009a  notifications on'
    else
      makoctl mode -a do-not-disturb >/dev/null
      osd $'\U000f009b  do not disturb'
    fi
    # Redraw the controls drawer: waybar (signal 8, see controls.sh) or quickshell.
    pkill -RTMIN+8 -x waybar 2>/dev/null
    qs ipc call bar refresh >/dev/null 2>&1   # quickshell (bar.sh)
    ;;
esac
