#!/usr/bin/env bash
# Lock the screen: quickshell's lock screen (Lock.qml), or hyprlock when that
# doesn't work out (quickshell isn't running, or didn't get the lock), so
# locking never silently does nothing. The time limits are for a quickshell that
# is frozen: it would never answer.
# SUPER + Esc, hypridle and the settings panel all run this.
#
#   lock.sh          lock
#   lock.sh rescue   only if the session is locked and nothing shows a lock
#                    screen: put hyprlock up (quickshell runs it as it starts)

# quickshell has the lock, confirmed by the compositor; give it up to $1 × 0.1 s
confirmed() {
  for _ in $(seq "$1"); do
    [[ $(timeout 1 qs ipc call lock secure 2>/dev/null) == true ]] && return 0
    sleep 0.1
  done
  return 1
}

if [[ ${1:-} == rescue ]]; then
  sleep 1
  [[ $(hyprctl locked) == true ]] || exit 0
  confirmed 10 && exit 0
else
  timeout 2 qs ipc call lock lock >/dev/null 2>&1 && confirmed 30 && exit 0
fi

pgrep -x hyprlock >/dev/null || exec hyprlock
