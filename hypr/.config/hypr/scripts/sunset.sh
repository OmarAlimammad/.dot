#!/bin/bash
# Toggle a warm night-light filter.

running() { pgrep -x hyprsunset >/dev/null; }

# Wait (at most 2 s) until hyprsunset is running / gone, so waybar redraws the
# new state: it takes ~200 ms to exit after pkill, and waybar would see it
# still running and keep showing "on".
wait_until() { for _ in $(seq 40); do "$@" && return; sleep 0.05; done; }

if running
then
  pkill -x hyprsunset
  wait_until eval '! running'
  notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f0599  night light off'
else
  hyprsunset -t 3500 >/dev/null 2>&1 &
  disown
  wait_until running
  notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f0594  night light on · 3500K'
fi

# Redraw the controls drawer: waybar (signal 8, see controls.sh) or quickshell.
pkill -RTMIN+8 -x waybar 2>/dev/null
qs ipc call bar refresh >/dev/null 2>&1   # quickshell (bar.sh)
