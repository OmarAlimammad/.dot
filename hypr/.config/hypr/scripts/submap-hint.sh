#!/usr/bin/env bash
# Hint for the SUPER + S system menu (binds.lua): lists the keys while the menu
# is open, and goes away when a key is pressed. Styled by [app-name=keys] in mako.
#
# usage: submap-hint.sh show | hide

id_file="${XDG_RUNTIME_DIR:-/tmp}/hypr-submap-hint"

case "$1" in
  show)
    notify-send -a keys -u low -t 0 -p \
      "system" \
      "N night light · C caffeine · G grayscale · D do not disturb
P power menu · T layout · R reload · Esc close" > "$id_file"
    ;;
  hide)
    [ -s "$id_file" ] && makoctl dismiss -n "$(cat "$id_file")" 2>/dev/null
    rm -f "$id_file"
    ;;
esac
