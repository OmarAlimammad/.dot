#!/usr/bin/env bash
# shot.sh — the shell side of the screenshot tool (Shot.qml).
#
#   shot.sh freeze DIR              grab every monitor into DIR/<name>.ppm (raw,
#                                   so it's fast), then print the monitors and
#                                   windows as one JSON object
#   shot.sh save SRC X Y W H        crop SRC (physical pixels) to a PNG in
#                                   ~/Pictures/Screenshots, and copy it
#   shot.sh keep SRC FROM           the editor's picture: to a PNG next to FROM,
#                                   the shot it was drawn on, as …-edited, and
#                                   copy it
#   shot.sh delete FILE…            delete saved screenshots
#
# save and keep print the PNG's path.

set -euo pipefail

runtime=${XDG_RUNTIME_DIR:-/tmp}
base=$runtime/qs-shot
saved=$HOME/Pictures/Screenshots

# free_name PATH_WITHOUT_EXTENSION → a .png that doesn't exist yet
free_name() {
  local out=$1.png n=2
  while [[ -e $out ]]; do out=$1-$((n++)).png; done
  echo "$out"
}

# wl-copy stays behind to serve the clipboard: keep it off our stdout, or
# quickshell waits for it to exit
copy() { wl-copy --type image/png <"$1" >/dev/null 2>&1; }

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
  src=$2 x=$3 y=$4 w=$5 h=$6
  mkdir -p "$saved"
  out=$(free_name "$saved/$(date +%F-%H%M%S)")
  ffmpeg -loglevel error -y -i "$src" -vf "crop=$w:$h:$x:$y" -frames:v 1 "$out"
  copy "$out"
  echo "$out"
  ;;

keep)
  src=$2 name=${3%.png}
  out=$(free_name "${name%-edited*}-edited")
  ffmpeg -loglevel error -y -i "$src" -frames:v 1 "$out"
  rm -f -- "$src"
  copy "$out"
  echo "$out"
  ;;

delete)
  shift
  for f in "$@"; do
    if [[ $f == "$saved"/*.png ]]; then rm -f -- "$f"; fi
  done
  ;;

*)
  echo "usage: shot.sh freeze DIR | save SRC X Y W H | keep SRC FROM | delete FILE…" >&2
  exit 1
  ;;
esac
