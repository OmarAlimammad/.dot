#!/usr/bin/env bash
# Open a menu: quickshell's (Menu.qml) when it runs, else the old rofi one.
# Pressing the same key again closes it; another menu key switches to that menu.
# "settings" is quickshell's settings panel (rofi fallback: the toggles menu).
#
# usage: menu.sh apps | clipboard | emoji | keybinds | power | settings

dir="$HOME/.config/hypr/scripts"

# qs exits non-zero when quickshell isn't running (waybar mode)
if [ "$1" = settings ]; then
  qs ipc call settings toggle >/dev/null 2>&1 && exit
else
  qs ipc call menu toggle "$1" >/dev/null 2>&1 && exit
fi

# rofi: any open rofi menu closes instead
pkill -x rofi && exit

case "$1" in
  apps)      rofi -show drun -show-icons ;;
  clipboard) sel=$(cliphist list | rofi -dmenu -display-columns 2 -p clipboard) &&
               printf '%s\n' "$sel" | cliphist decode | wl-copy ;;
  emoji)     rofi -modi emoji -show emoji ;;
  keybinds)  "$dir/keybinds.sh" ;;
  settings)  "$dir/toggles.sh" ;;
  power)     "$dir/powermenu.sh" ;;
  *) echo "usage: menu.sh apps|clipboard|emoji|keybinds|power|settings" >&2; exit 1 ;;
esac
