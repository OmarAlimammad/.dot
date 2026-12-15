#!/usr/bin/env bash
# Toggle mako's do-not-disturb mode (defined in mako's config).
# The on-screen display stays visible in DND, so the confirmation always shows.
#
# usage: dnd.sh [--toggle]   toggle DND and refresh waybar
#        dnd.sh --waybar     JSON for waybar's custom/dnd module

is_on() { makoctl mode | grep -qx do-not-disturb; }

osd() { notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd "$1"; }

case "${1:---toggle}" in
  --waybar)
    if is_on; then
      echo '{"text": "󰂛", "alt": "on", "class": "on", "tooltip": "Do not disturb: on"}'
    else
      echo '{"text": "󰂚", "alt": "off", "class": "off", "tooltip": "Do not disturb: off"}'
    fi
    ;;
  --toggle|*)
    if is_on; then
      makoctl mode -r do-not-disturb >/dev/null
      osd $'\U000f009a  notifications on'
    else
      makoctl mode -a do-not-disturb >/dev/null
      osd $'\U000f009b  do not disturb'
    fi
    # Tell waybar's custom/dnd module (signal 9) to refresh right away.
    pkill -RTMIN+9 -x waybar 2>/dev/null
    ;;
esac
