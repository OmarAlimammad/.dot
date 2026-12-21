#!/usr/bin/env bash
# shot.sh — the shell side of the screenshot tool (Shot.qml).
#
#   shot.sh freeze DIR              grab every monitor into DIR/<name>.ppm (raw,
#                                   so it's fast), then print the monitors and
#                                   windows as one JSON object
#   shot.sh save SRC X Y W H CLIP   crop SRC (physical pixels) to a PNG and copy
#                                   it; saved in ~/Pictures/Screenshots unless
#                                   CLIP is 1. Prints the PNG's path.
#   shot.sh delete FILE             delete a saved screenshot

set -euo pipefail

runtime=${XDG_RUNTIME_DIR:-/tmp}
base=$runtime/qs-shot
saved=$HOME/Pictures/Screenshots

case ${1:-} in
freeze)
  dir=$2
  [[ $dir == "$base"/* ]] || { echo "bad dir: $dir" >&2; exit 1; }
  rm -rf "$base"
  mkdir -p "$dir"
  monitors=$(hyprctl -j monitors)
  while read -r name; do
    grim -o "$name" -t ppm "$dir/$name.ppm" &
  done < <(jq -r '.[].name' <<<"$monitors")
  wait
  jq -nc --argjson m "$monitors" --argjson c "$(hyprctl -j clients)" \
    '{monitors: $m, clients: $c}'
  ;;

save)
  src=$2 x=$3 y=$4 w=$5 h=$6 clip=$7
  if [[ $clip == 1 ]]; then
    out=$runtime/qs-shot-clip.png
  else
    mkdir -p "$saved"
    out=$saved/$(date +%F-%H%M%S).png
    n=1
    while [[ -e $out ]]; do out=$saved/$(date +%F-%H%M%S)-$((n++)).png; done
  fi
  ffmpeg -loglevel error -y -i "$src" -vf "crop=$w:$h:$x:$y" -frames:v 1 "$out"
  # wl-copy stays behind to serve the clipboard: keep it off our stdout, or
  # quickshell waits for it to exit
  wl-copy --type image/png <"$out" >/dev/null 2>&1
  echo "$out"
  ;;

delete)
  [[ $2 == "$saved"/* || $2 == "$runtime"/qs-shot-clip.png ]] && rm -f -- "$2"
  ;;

*)
  echo "usage: shot.sh freeze DIR | save SRC X Y W H CLIP | delete FILE" >&2
  exit 1
  ;;
esac
