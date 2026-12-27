#!/bin/sh
# idle-sleep.sh — suspend after being idle (hypridle.conf), but not while a
# timer runs or rings (quickshell's Chrono.qml): a sleeping laptop can't ring.
# It waits for that and suspends afterwards; hypridle stops it (pkill) as soon
# as you're back. If quickshell doesn't answer, it just suspends.

while [ "$(timeout 5 qs ipc call timer busy 2>/dev/null)" = true ]; do
  sleep 10
done
systemctl suspend
