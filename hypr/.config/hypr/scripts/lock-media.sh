#!/usr/bin/env bash
# Now-playing text and controls for hyprlock (hyprlock.conf calls this every second).
# Prints nothing when cliamp is not running, so the lock screen stays clean.
#
# usage: lock-media.sh title | artist | prev | toggle | next

# cliamp only, same as the settings panel (browser video, mpv, … are ignored)
PLAYER=(-p cliamp)

status=$(playerctl "${PLAYER[@]}" status 2>/dev/null)
[ "$status" = "Playing" ] || [ "$status" = "Paused" ] || exit 0

# hyprlock renders Pango markup: escape &, < and >
esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }

# Cut long strings with an ellipsis
cut_to() { awk -v n="$1" '{ if (length($0) > n) print substr($0, 1, n - 1) "…"; else print }'; }

case "$1" in
  title)  playerctl "${PLAYER[@]}" metadata title  2>/dev/null | cut_to 48 | esc ;;
  artist) playerctl "${PLAYER[@]}" metadata artist 2>/dev/null | cut_to 48 | esc ;;
  prev)   printf '\U000f04ae' ;;                                   # 󰒮
  next)   printf '\U000f04ad' ;;                                   # 󰒭
  toggle) [ "$status" = "Playing" ] && printf '\U000f03e4' || printf '\U000f040a' ;; # 󰏤 / 󰐊
esac
