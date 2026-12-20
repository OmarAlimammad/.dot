#!/usr/bin/env bash

# Caffeine/Idle Inhibitor toggle script for Hyprland
# Allows manual toggling of hypridle to keep the system awake.

enable_caffeine() {
    if pgrep -x "hypridle" > /dev/null; then
        pkill -x hypridle
        # Wait (at most 2 s) for it to exit, or waybar redraws too early and
        # still shows caffeine off.
        for _ in $(seq 40); do pgrep -x hypridle >/dev/null || break; sleep 0.05; done
    fi
    notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f0176  caffeine on · no lock or sleep'
}

disable_caffeine() {
    if ! pgrep -x "hypridle" > /dev/null; then
        # Start hypridle in the background, fully detached
        nohup hypridle >/dev/null 2>&1 &
        disown
        # Wait a tiny bit to make sure it starts successfully
        sleep 0.1
    fi
    notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f0176  caffeine off'
}

toggle_caffeine() {
    if pgrep -x "hypridle" > /dev/null; then
        enable_caffeine
    else
        disable_caffeine
    fi
}

# Redraw the controls drawer: waybar (signal 8, see controls.sh) or quickshell.
refresh_waybar() {
    pkill -RTMIN+8 -x waybar 2>/dev/null
    qs ipc call bar refresh >/dev/null 2>&1   # quickshell (bar.sh)
}

status_caffeine() {
    if pgrep -x "hypridle" > /dev/null; then
        echo "Inactive" # Caffeine is inactive (hypridle is running)
    else
        echo "Active" # Caffeine is active (hypridle is paused/stopped)
    fi
}

status_json() {
    if pgrep -x "hypridle" > /dev/null; then
        # Caffeine is inactive (hypridle is running)
        echo '{"text": "", "alt": "inactive", "class": "inactive", "tooltip": "Caffeine Inactive"}'
    else
        # Caffeine is active (hypridle is stopped)
        echo '{"text": "", "alt": "active", "class": "active", "tooltip": "Caffeine Active"}'
    fi
}

case "$1" in
    --enable)
        enable_caffeine
        refresh_waybar
        ;;
    --disable)
        disable_caffeine
        refresh_waybar
        ;;
    --status)
        status_caffeine
        ;;
    --waybar)
        status_json
        ;;
    --toggle|*)
        toggle_caffeine
        refresh_waybar
        ;;
esac
