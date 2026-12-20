#!/usr/bin/env bash
# Open a menu: quickshell's (Menu.qml) when it runs, else the old rofi one.
# Pressing the same key again closes it; another menu key switches to that menu.
#
# usage: menu.sh apps | clipboard | emoji | keybinds | toggles | power

dir="$HOME/.config/hypr/scripts"

# qs exits non-zero when quickshell isn't running (waybar mode)
qs ipc call menu toggle "$1" >/dev/null 2>&1 && exit

# rofi: any open rofi menu closes instead
pkill -x rofi && exit

case "$1" in
  apps)      rofi -show drun -show-icons ;;
  clipboard) sel=$(cliphist list | rofi -dmenu -display-columns 2 -p clipboard) &&
               printf '%s\n' "$sel" | cliphist decode | wl-copy ;;
  emoji)     rofi -modi emoji -show emoji ;;
  keybinds)  "$dir/keybinds.sh" ;;
  toggles)   "$dir/toggles.sh" ;;
  power)     "$dir/powermenu.sh" ;;
  *) echo "usage: menu.sh apps|clipboard|emoji|keybinds|toggles|power" >&2; exit 1 ;;
esac
