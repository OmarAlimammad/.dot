#!/usr/bin/env bash
# The controls drawer in waybar (gear icon) and the SUPER + S menu (toggles.sh,
# which sources this file for the *_on checks).
#
# usage: controls.sh --waybar gear|night|grayscale|layout   JSON for a waybar module
#        controls.sh --cycle-profile                        power-saver → balanced → performance
#        controls.sh --refresh                              redraw the toggle modules now
#
# Signals: every toggle (caffeine, dnd, night light, grayscale, the gear) is
# redrawn on RTMIN+8; the layout icon on RTMIN+10, which Hyprland also sends on
# every workspace switch (helpers.lua), since the layout is per workspace.

caffeine_on() { # quickshell's caffeine, or (waybar mode) hypridle stopped
  local s
  if s=$(qs ipc call caffeine state 2>/dev/null); then [ "$s" = true ]
  else ! pgrep -x hypridle >/dev/null; fi
}
dnd_on() {     # quickshell's do-not-disturb, or mako's when it isn't running
  local s
  if s=$(qs ipc call notifs dnd 2>/dev/null); then [ "$s" = true ]
  else makoctl mode | grep -qx do-not-disturb; fi
}
night_on()     { pgrep -x hyprsunset >/dev/null; }
grayscale_on() {
  local s
  s=$(hyprctl getoption decoration:screen_shader | awk '/str:/ {print $2}')
  [ -n "$s" ] && [ "$s" != "[[EMPTY]]" ]
}
current_layout() { hyprctl activeworkspace -j | jq -r '.tiledLayout // "scrolling"'; }

refresh_bar() {
  pkill -RTMIN+8 -x waybar 2>/dev/null; pkill -RTMIN+10 -x waybar 2>/dev/null
  qs ipc call bar refresh >/dev/null 2>&1   # quickshell (bar.sh)
}

osd() { "$HOME/.config/hypr/scripts/osd.sh" show "$1"; }

# Sourced by toggles.sh: only the functions above.
[[ "${BASH_SOURCE[0]}" == "$0" ]] || return 0

# {"text", "class", "tooltip"} for a module that is on or off.
toggle_json() {   # icon name check…
  local icon=$1 name=$2; shift 2
  if "$@"; then
    printf '{"text":"%s","class":"on","tooltip":"%s: on"}\n' "$icon" "$name"
  else
    printf '{"text":"%s","class":"off","tooltip":"%s: off"}\n' "$icon" "$name"
  fi
}

waybar_json() {
  case "$1" in
    gear)
      # Lit up when anything in the drawer is on, so a forgotten toggle shows.
      local on=()
      caffeine_on  && on+=("caffeine")
      dnd_on       && on+=("do not disturb")
      night_on     && on+=("night light")
      grayscale_on && on+=("grayscale")
      if [ ${#on[@]} -gt 0 ]; then
        local list; list=$(printf '%s, ' "${on[@]}"); list=${list%, }
        printf '{"text":"%s","class":"active","tooltip":"On: %s"}\n' $'\U000f0493' "$list"
      else
        printf '{"text":"%s","class":"idle","tooltip":"Controls"}\n' $'\U000f0493'
      fi
      ;;
    night)     toggle_json $'\U000f0594' "Night light" night_on ;;
    grayscale) toggle_json $'\U000f0301' "Grayscale" grayscale_on ;;
    layout)
      local l; l=$(current_layout)
      if [ "$l" = "scrolling" ]; then
        printf '{"text":"%s","class":"scrolling","tooltip":"Layout: scrolling"}\n' $'\U000f056c'
      else
        printf '{"text":"%s","class":"%s","tooltip":"Layout: %s"}\n' $'\U000f0574' "$l" "$l"
      fi
      ;;
  esac
}

cycle_profile() {
  local next icon
  case "$(powerprofilesctl get)" in
    power-saver) next=balanced;    icon=$'\U000f04c5' ;;
    balanced)    next=performance; icon=$'\U000f140b' ;;
    *)           next=power-saver; icon=$'\U000f032a' ;;
  esac
  powerprofilesctl set "$next" && osd "$icon  $next"
}

case "$1" in
  --waybar)        waybar_json "$2" ;;
  --cycle-profile) cycle_profile ;;
  --refresh)       refresh_bar ;;
esac
