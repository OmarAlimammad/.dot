#!/usr/bin/env bash
# SUPER + S: the toggles menu, styled like the power menu (powermenu.sh).
# Each line shows what the toggle is right now. The same toggles are in
# waybar's controls drawer (the gear); the on/off checks live in controls.sh.

dir="$HOME/.config/hypr/scripts"
source "$dir/controls.sh"

on_off() { if "$@"; then echo on; else echo off; fi; }

dnd=$'\U000f009b  Do not disturb · '"$(on_off dnd_on)"
caffeine=$'\U000f0176  Caffeine · '"$(on_off caffeine_on)"
night=$'\U000f0594  Night light · '"$(on_off night_on)"
grayscale=$'\U000f0301  Grayscale · '"$(on_off grayscale_on)"
layoutline=$'\U000f0570  Layout · '"$(current_layout)"

chosen=$(printf '%s\n' "$dnd" "$caffeine" "$night" "$grayscale" "$layoutline" |
  rofi -dmenu -i -no-custom -p "toggles" -theme-str 'listview { lines: 5; }')

case "$chosen" in
  "$dnd")        "$dir/dnd.sh" ;;
  "$caffeine")   "$dir/caffeine.sh" ;;
  "$night")      "$dir/sunset.sh" ;;
  "$grayscale")  "$dir/grayscale.sh" ;;
  "$layoutline") hyprctl eval 'toggle_layout()' >/dev/null   # defined in modules/helpers.lua
                 qs ipc call bar refresh >/dev/null 2>&1 ;;
esac
