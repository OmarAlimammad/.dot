#!/usr/bin/env bash
# Toggle a warm night-light filter.

running() { pgrep -x hyprsunset >/dev/null; }

# Wait (at most 2 s) until hyprsunset is running / gone, so the bar sees the
# new state: it takes ~200 ms to exit after pkill.
wait_until() { for _ in $(seq 40); do "$@" && return; sleep 0.05; done; }

if running
then
  pkill -x hyprsunset
  wait_until eval '! running'
  "$HOME/.config/hypr/scripts/osd.sh" show $'\U000f0599  night light off'
else
  hyprsunset -t 3500 >/dev/null 2>&1 &
  disown
  wait_until running
  "$HOME/.config/hypr/scripts/osd.sh" show $'\U000f0594  night light on · 3500K'
fi

# Tell quickshell (the gear, the settings panel)
qs ipc call bar refresh >/dev/null 2>&1
