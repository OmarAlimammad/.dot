#!/usr/bin/env bash
# On-screen display for volume, mic, brightness and the toggles.
# Drawn by quickshell (Osd.qml) when it runs, else by mako ([app-name=osd] in
# its config; the synchronous hint makes each value replace the last popup).
#
# usage: osd.sh volume up|down|mute
#        osd.sh mic mute
#        osd.sh brightness up|down
#        osd.sh show <text> [percent]     just show something (the toggle scripts)

SINK=@DEFAULT_AUDIO_SINK@
SOURCE=@DEFAULT_AUDIO_SOURCE@
STEP=5

show() { # show <text> [percent]
  # qs exits non-zero when quickshell isn't running (waybar mode): use mako.
  qs ipc call osd popup "$1" "${2:--1}" >/dev/null 2>&1 && return
  local args=(-a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd)
  [ -n "${2:-}" ] && args+=(-h "int:value:$2")
  notify-send "${args[@]}" "$1"
}

# "Volume: 0.45 [MUTED]" -> "45 muted"
read_volume() {
  wpctl get-volume "$1" | awk '{ printf "%d %s\n", $2 * 100 + 0.5, ($3 == "[MUTED]" ? "muted" : "on") }'
}

if [ "${1:-}" = show ]; then show "${2:-}" "${3:-}"; exit; fi

case "$1 ${2:-}" in
  "volume up")   wpctl set-mute "$SINK" 0; wpctl set-volume -l 1 "$SINK" "${STEP}%+" ;;
  "volume down") wpctl set-volume "$SINK" "${STEP}%-" ;;
  "volume mute") wpctl set-mute "$SINK" toggle ;;
  "mic mute")    wpctl set-mute "$SOURCE" toggle ;;
  "brightness up")   brightnessctl -q -e4 -n2 set "${STEP}%+" ;;
  "brightness down") brightnessctl -q -e4 -n2 set "${STEP}%-" ;;
  *) echo "usage: $0 volume up|down|mute | mic mute | brightness up|down" >&2; exit 1 ;;
esac

case "$1" in
  volume)
    read -r vol state < <(read_volume "$SINK")
    if [ "$state" = muted ]; then
      show $'\U000f075f  muted' 0
    else
      if   [ "$vol" -ge 60 ]; then icon=$'\U000f057e'
      elif [ "$vol" -ge 25 ]; then icon=$'\U000f0580'
      else                         icon=$'\U000f057f'; fi
      show "$icon  $vol%" "$vol"
    fi
    ;;
  mic)
    read -r _ state < <(read_volume "$SOURCE")
    if [ "$state" = muted ]; then show $'\U000f036d  mic muted'; else show $'\U000f036c  mic on'; fi
    ;;
  brightness)
    pct=$(brightnessctl -m | awk -F, '{ gsub("%", "", $4); print $4 }')
    show $'\U000f00e0  '"$pct%" "$pct"
    ;;
esac
