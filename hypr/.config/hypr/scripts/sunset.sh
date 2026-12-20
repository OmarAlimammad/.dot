#!/bin/bash
# Toggle a warm night-light filter.

if pgrep -x "hyprsunset" > /dev/null
then
  pkill -x hyprsunset
  notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f0599  night light off'
else
  hyprsunset -t 3500 >/dev/null 2>&1 &
  disown
  notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f0594  night light on · 3500K'
fi

# Redraw the controls drawer in waybar (signal 8, see controls.sh).
pkill -RTMIN+8 -x waybar 2>/dev/null
