#!/usr/bin/env bash
# Searchable list of every Hyprland keybind that has a description.
# Descriptions come from the bind() calls in modules/binds.lua, so this never goes out of date.

hyprctl binds -j | jq -r '
  def mods:
    [ (if (.modmask / 64 | floor) % 2 == 1 then "SUPER" else empty end),
      (if (.modmask / 4  | floor) % 2 == 1 then "CTRL"  else empty end),
      (if (.modmask / 8  | floor) % 2 == 1 then "ALT"   else empty end),
      (if  .modmask              % 2 == 1 then "SHIFT" else empty end) ];
  .[]
  | select(.has_description)
  | ((mods + [.key]) | join(" + ")) + "\t" + .description
' | column -t -s $'\t' |
  rofi -dmenu -i -p "keybinds" -no-custom \
    -theme-str 'window { width: 720px; } listview { lines: 14; }' >/dev/null
