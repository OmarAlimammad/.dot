#!/usr/bin/env bash
# Night light: a warm filter over the screen (hyprsunset).
#
#   sunset.sh             on / off, at the level picked last (3500 K at first)
#   sunset.sh set <K>     that level, turning it on if it's off (the slider in
#                         the settings panel)
#   sunset.sh level       print the level

STATE="${XDG_STATE_HOME:-$HOME/.local/state}/night-light"     # the level, in K

running() { pgrep -x hyprsunset >/dev/null; }
valid() { [[ "$1" =~ ^[0-9]{4}$ ]] && (( 10#$1 >= 2000 && 10#$1 <= 6000 )); }

level() {
  local k
  read -r k 2>/dev/null <"$STATE"
  valid "$k" && echo "$k" || echo 3500
}

# Wait (at most 2 s) until something is true, so the bar sees the new state:
# hyprsunset takes ~200 ms to exit after pkill.
wait_until() { for _ in $(seq 40); do "$@" && return; sleep 0.05; done; return 1; }

start() {
  hyprsunset -t "$1" >/dev/null 2>&1 &
  disown
  wait_until running
}
apply() { [ "$(hyprctl hyprsunset temperature "$1" 2>/dev/null)" = ok ]; }

# Tell quickshell (the gear, the settings panel)
refresh() { qs ipc call bar refresh >/dev/null 2>&1; }

case "${1:-}" in
  level) level ;;
  set)
    valid "${2:-}" || { echo "sunset.sh set <2000-6000>" >&2; exit 2; }
    mkdir -p "${STATE%/*}" && echo "$2" >"$STATE"
    # just started: its socket can take a moment
    if running; then wait_until apply "$2"
    else start "$2"; refresh; fi ;;
  "")
    if running; then
      pkill -x hyprsunset
      wait_until eval '! running'
      "$HOME/.config/hypr/scripts/osd.sh" show $'\U000f0599  night light off'
    else
      k=$(level)
      start "$k"
      "$HOME/.config/hypr/scripts/osd.sh" show $'\U000f0594  night light on · '"${k}K"
    fi
    refresh ;;
  *) echo "sunset.sh [set <K> | level]" >&2; exit 2 ;;
esac
