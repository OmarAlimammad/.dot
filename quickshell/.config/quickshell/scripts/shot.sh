#!/usr/bin/env bash
# shot.sh — the shell side of the screenshot tool (Shot.qml).
#
#   shot.sh freeze DIR              grab every monitor into DIR/<name>.ppm (raw,
#                                   so it's fast), then print the monitors and
#                                   windows as one JSON object
#   shot.sh save SRC X Y W H TO     crop SRC (physical pixels) to a PNG. TO:
#                                     file   ~/Pictures/Screenshots, and copy it
#                                     clip   only copy it
#                                     edit   neither: it goes to the editor first
#   shot.sh keep SRC TO [FROM]      the editor's picture, to a PNG and copied. TO
#                                   is file or clip; FROM is the shot it was
#                                   drawn on (saved next to it as …-edited)
#   shot.sh delete FILE             delete a saved screenshot
#
# save and keep print the PNG's path.

set -euo pipefail

runtime=${XDG_RUNTIME_DIR:-/tmp}
base=$runtime/qs-shot
clips=$runtime/qs-shot-clips        # clipboard-only shots: just the last one
saved=$HOME/Pictures/Screenshots

# free_name PATH_WITHOUT_EXTENSION → a .png that doesn't exist yet
free_name() {
  local out=$1.png n=2
  while [[ -e $out ]]; do out=$1-$((n++)).png; done
  echo "$out"
}

new_file() {
  mkdir -p "$saved"
  free_name "$saved/$(date +%F-%H%M%S)"
}

# a new name each time, or quickshell would show the picture it has cached
new_clip() {
  rm -rf "$clips"
  mkdir -p "$clips"
  echo "$clips/$(date +%s%N).png"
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
  src=$2 x=$3 y=$4 w=$5 h=$6 to=$7
  case $to in
    edit) out=${src%/*}/edit.png ;;
    clip) out=$(new_clip) ;;
    *)    out=$(new_file) ;;
  esac
  ffmpeg -loglevel error -y -i "$src" -vf "crop=$w:$h:$x:$y" -frames:v 1 "$out"
  [[ $to == edit ]] || copy "$out"
  echo "$out"
  ;;

keep)
  src=$2 to=$3 from=${4:-}
  if [[ $to == clip ]]; then
    out=$(new_clip)
  elif [[ -n $from ]]; then
    name=${from%.png}
    out=$(free_name "${name%-edited*}-edited")
  else
    out=$(new_file)
  fi
  ffmpeg -loglevel error -y -i "$src" -frames:v 1 "$out"
  rm -f -- "$src"
  copy "$out"
  echo "$out"
  ;;

delete)
  [[ $2 == "$saved"/* || $2 == "$clips"/* ]] && rm -f -- "$2"
  ;;

*)
  echo "usage: shot.sh freeze DIR | save SRC X Y W H TO | keep SRC TO [FROM] | delete FILE" >&2
  exit 1
  ;;
esac
