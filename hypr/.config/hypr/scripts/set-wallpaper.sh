#!/usr/bin/env bash
# set-wallpaper /path/to/image — the desktop now, and every boot and lock after.
# Saves it as ~/.config/hypr/wallpaper.png (autostart, hyprlock) and shows it
# with awww (the quickshell lock reads it from there).
set -euo pipefail

src=${1:?usage: set-wallpaper /path/to/image}
[[ -f $src ]] || { echo "set-wallpaper: no such file: $src" >&2; exit 1; }

dest=~/.config/hypr/wallpaper.png
tmp=$(mktemp --suffix=.png)
if [[ ${src,,} == *.png ]]; then
  cp "$src" "$tmp"
else
  ffmpeg -loglevel error -y -i "$src" -frames:v 1 "$tmp"   # jpg, webp, … → png
fi
mv "$tmp" "$dest"

awww img "$dest" --transition-type=fade
