#!/usr/bin/env bash

# Hyprland Grayscale Shader Toggle Script

SHADER_PATH="$HOME/.config/hypr/shaders/grayscale.frag"

CURRENT_SHADER=$(hyprctl getoption decoration:screen_shader | grep 'str:' | awk '{print $2}')

if [ -n "$CURRENT_SHADER" ] && [ "$CURRENT_SHADER" != "[[EMPTY]]" ]; then
    hyprctl eval 'hl.config({ decoration = { screen_shader = "" } })'
    notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f0301  grayscale off'
else
    hyprctl eval "hl.config({ decoration = { screen_shader = \"$SHADER_PATH\" } })"
    notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f0301  grayscale on'
fi

# Redraw the controls drawer: waybar (signal 8, see controls.sh) or quickshell.
pkill -RTMIN+8 -x waybar 2>/dev/null
qs ipc call bar refresh >/dev/null 2>&1   # quickshell (bar.sh)
