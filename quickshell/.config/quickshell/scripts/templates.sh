#!/usr/bin/env bash
# templates.sh — the files behind the templates menu (Menus.qml, SUPER + ,).
#
# A template is just its text: one plain file each in
# ~/.local/share/templates. No names; you search the content (your comments).
# Order: last used first (copying one touches it).
#
#   templates.sh list           every template, newest first: path \x1f text \x1e
#   templates.sh add <id>       cliphist entry <id> becomes a template and
#                               leaves the history (prints "added" or "exists")
#   templates.sh copy <file>    onto the clipboard, and to the top of the list
#   templates.sh delete <file>  into .trash/ next to them (not gone for good)

set -euo pipefail
dir="${XDG_DATA_HOME:-$HOME/.local/share}/templates"
mkdir -p "$dir"

case "${1:-}" in
  list)
    find "$dir" -maxdepth 1 -type f -name '*.txt' -printf '%T@\t%p\n' | sort -rn | cut -f2- |
      while IFS= read -r f; do
        printf '%s\x1f' "$f"
        cat -- "$f"
        printf '\x1e'
      done
    ;;

  add)
    id=$2
    tmp=$(mktemp "$dir/.new.XXXXXX")
    trap 'rm -f "$tmp"' EXIT
    cliphist decode "$id" > "$tmp"
    [ -s "$tmp" ] || exit 1
    result=added
    found=""
    for f in "$dir"/*.txt; do
      [ -e "$f" ] && cmp -s "$tmp" "$f" && { found=$f; break; }
    done
    if [ -n "$found" ]; then
      touch -- "$found"
      result=exists
    else
      mv "$tmp" "$dir/$(date +%Y%m%d-%H%M%S-%N).txt"
    fi
    # out of the clipboard history: it's a template now
    cliphist list | grep -m1 -P "^$id\t" | cliphist delete || true
    echo "$result"
    ;;

  copy)
    touch -- "$2"
    wl-copy < "$2"
    ;;

  delete)
    mkdir -p "$dir/.trash"
    mv -- "$2" "$dir/.trash/"
    ;;

  *)
    sed -n '2,13p' "$0" >&2
    exit 2
    ;;
esac
