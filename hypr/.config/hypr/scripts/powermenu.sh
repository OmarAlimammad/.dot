#!/usr/bin/env bash

lock=$'\U000f033e  Lock'
logout=$'\U000f0343  Log Out'
suspend=$'\U000f04b2  Suspend'
reboot=$'\U000f0709  Reboot'
shutdown=$'\U000f0425  Shutdown'

menu() { rofi -dmenu -i -no-custom -p "$1" -theme-str 'listview { lines: 5; }'; }

# Ask before anything that closes your apps.
confirm() {
  [ "$(printf 'No\nYes' | rofi -dmenu -i -no-custom -p "$1?" -theme-str 'listview { lines: 2; }')" = "Yes" ]
}

chosen=$(printf '%s\n' "$lock" "$suspend" "$logout" "$reboot" "$shutdown" | menu "power")

case "$chosen" in
  "$lock")     pidof hyprlock || hyprlock ;;   # direct: works even with caffeine on
  "$suspend")  systemctl suspend ;;
  "$logout")   confirm "Log out"  && loginctl terminate-user "$USER" ;;
  "$reboot")   confirm "Reboot"   && systemctl reboot ;;
  "$shutdown") confirm "Shut down" && systemctl poweroff ;;
esac
