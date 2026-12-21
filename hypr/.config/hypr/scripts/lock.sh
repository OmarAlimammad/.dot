#!/usr/bin/env bash
# Lock the screen: quickshell's lock screen (Lock.qml), or hyprlock if
# quickshell isn't running, so locking never silently does nothing.
# SUPER + Esc, hypridle and the settings panel all run this.

qs ipc call lock lock >/dev/null 2>&1 || exec hyprlock
