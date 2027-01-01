#!/usr/bin/env bash
# set-wallpaper /path/to/image — the desktop now, and every boot and lock after.
# Shows it with awww and links ~/.config/hypr/wallpaper.png to it (autostart,
# hyprlock, the quickshell lock), so the picture has to stay where it is.
# A jpg, webp, … gets a png next to it, and that is the one linked.
set -euo pipefail

src=${1:?usage: set-wallpaper /path/to/image}
[[ -f $src ]] || { echo "set-wallpaper: no such file: $src" >&2; exit 1; }
src=$(realpath -- "$src")

if [[ ${src,,} != *.png ]]; then
  png=${src%.*}.png
  # one that is already there is used as it is, never written over
  [[ -e $png ]] || ffmpeg -loglevel error -n -i "$src" -frames:v 1 "$png" </dev/null
  src=$png
fi

# if awww isn't running, the link is still set for the next boot
shown=0
awww img "$src" --transition-type=random || shown=$?
# relative, so it also works from another home directory
ln -sfnr -- "$src" ~/.config/hypr/wallpaper.png
# the lock screen and the overview keep the picture in memory: read the new one
qs ipc call lock wallpaper >/dev/null 2>&1 || true
exit "$shown"
