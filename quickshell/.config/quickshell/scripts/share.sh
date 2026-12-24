#!/usr/bin/env bash
# share.sh — what the screen sharing portal runs to ask what to share
# (custom_picker_binary in ~/.config/hypr/xdph.conf). It hands the question to
# quickshell (Share.qml) and prints the answer, which is all the portal reads:
#
#   share.sh [--allow-token]     ask; the choices are in XDPH_*_SHARING_LIST
#   share.sh answer DIR TEXT     quickshell's answer to the question in DIR
#                                (empty: cancelled)
#
# The portal waits for this to end and does nothing else meanwhile, so it must
# never get stuck: when quickshell isn't there, Hyprland's own picker takes
# over; when quickshell restarts halfway, it gets asked again.

set -uo pipefail

if [[ ${1:-} == answer ]]; then
  printf '%s' "$3" >"$2/answer.new" && mv "$2/answer.new" "$2/answer"
  exit
fi

base=${XDG_RUNTIME_DIR:-/tmp}/qs-share
dir=$base/$(date +%s%N)

call() { timeout 2 qs ipc call share "$@" 2>/dev/null; }
ask() {
  for _ in 1 2 3 4; do
    [[ $(call ask "$dir") == ok ]] && return 0
    sleep 0.25
  done
  return 1
}
stock() {
  rm -rf "$dir"
  trap - EXIT
  exec hyprland-share-picker "$@"
}

rm -rf "$base"
mkdir -p "$dir" || stock "$@"
trap 'call drop "$dir" >/dev/null; rm -rf "$dir"' EXIT
trap 'exit 1' TERM INT HUP

# what the screens look like now, before the picker covers them
monitors=$(hyprctl -j monitors)
while read -r name; do
  grim -o "$name" -t ppm "$dir/$name.ppm" 2>/dev/null &
done < <(jq -r '.[].name' <<<"$monitors")

jq -n --argjson m "$monitors" --argjson c "$(hyprctl -j clients)" \
  '{
    outputs: (env.XDPH_OUTPUT_SHARING_LIST // ""),
    windows: (env.XDPH_WINDOW_SHARING_LIST // ""),
    workspaces: (env.XDPH_WORKSPACE_SHARING_LIST_V2 // ""),
    monitors: $m, clients: $c
  }' >"$dir/request.json" || stock "$@"
wait

ask || stock "$@"

exec {nap}<> <(:)                # a sleep that doesn't start a process
tick=0
while [[ ! -e $dir/answer ]]; do
  read -rt 0.05 -u "$nap"
  ((++tick % 20)) && continue
  [[ $(call asking) == "$dir" ]] && continue
  sleep 0.3                      # answered this very moment?
  [[ -e $dir/answer ]] || ask || stock "$@"
done

answer=$(<"$dir/answer")
trap - EXIT
rm -rf "$dir"
[[ -z $answer ]] || printf '%s\n' "$answer"
