#!/usr/bin/env bash

# Hyprland Grayscale Shader Toggle Script

SHADER_PATH="$HOME/.config/hypr/shaders/grayscale.frag"

CURRENT_SHADER=$(hyprctl getoption decoration:screen_shader | grep 'str:' | awk '{print $2}')

if [ -n "$CURRENT_SHADER" ] && [ "$CURRENT_SHADER" != "[[EMPTY]]" ]; then
    hyprctl eval 'hl.config({ decoration = { screen_shader = "" } })'
    "$HOME/.config/hypr/scripts/osd.sh" show $'\U000f0301  grayscale off'
else
    hyprctl eval "hl.config({ decoration = { screen_shader = \"$SHADER_PATH\" } })"
    "$HOME/.config/hypr/scripts/osd.sh" show $'\U000f0301  grayscale on'
fi

# Tell quickshell (the gear, the settings panel)
qs ipc call bar refresh >/dev/null 2>&1
