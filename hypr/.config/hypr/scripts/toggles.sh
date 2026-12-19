#!/usr/bin/env bash
# SUPER + S: the toggles menu, styled like the power menu (powermenu.sh).
# Each line shows what the toggle is right now.

on_off() { if "$@"; then echo on; else echo off; fi; }

night_on()     { pgrep -x hyprsunset >/dev/null; }
caffeine_on()  { ! pgrep -x hypridle >/dev/null; }   # caffeine = hypridle stopped
grayscale_on() {
  local s
  s=$(hyprctl getoption decoration:screen_shader | awk '/str:/ {print $2}')
  [ -n "$s" ] && [ "$s" != "[[EMPTY]]" ]
}
layout=$(hyprctl activeworkspace -j | jq -r '.tiledLayout // "scrolling"')

night=$'\U000f0594  Night light · '"$(on_off night_on)"
caffeine=$'\U000f0176  Caffeine · '"$(on_off caffeine_on)"
grayscale=$'\U000f0301  Grayscale · '"$(on_off grayscale_on)"
layoutline=$'\U000f0570  Layout · '"$layout"

chosen=$(printf '%s\n' "$night" "$caffeine" "$grayscale" "$layoutline" |
  rofi -dmenu -i -no-custom -p "toggles" -theme-str 'listview { lines: 4; }')

dir="$HOME/.config/hypr/scripts"
case "$chosen" in
  "$night")      "$dir/sunset.sh" ;;
  "$caffeine")   "$dir/caffeine.sh" ;;
  "$grayscale")  "$dir/grayscale.sh" ;;
  "$layoutline") hyprctl eval 'toggle_layout()' >/dev/null ;;   # defined in modules/helpers.lua
esac
