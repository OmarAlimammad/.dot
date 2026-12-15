#!/usr/bin/env bash
# Toggle mako's built-in do-not-disturb mode.

if makoctl mode | grep -qx do-not-disturb; then
  makoctl mode -r do-not-disturb >/dev/null
  notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f009a  notifications on'
else
  # Show the confirmation first: it would be hidden once the mode is on.
  notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:osd $'\U000f009b  do not disturb'
  sleep 1.2
  makoctl mode -a do-not-disturb >/dev/null
fi
