#!/usr/bin/env bash
# How many updates are waiting, for the system panel (Sys.qml): prints
# "<from the repos> <from the AUR>", or nothing if it can't tell (offline and
# never asked before).
#
# It asks the servers at most every three hours; in between it only checks
# which of the known ones are still not installed. Never touches pacman's own
# databases: it keeps a copy (the way checkupdates does), so it needs no root
# and can't leave you with a half-done `pacman -Sy`.
#
# usage: updates.sh          updates.sh now     ask the servers anyway

set -u
dir="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell-updates"
mkdir -p "$dir"
exec 9> "$dir/lock"
flock -n 9 || flock 9                  # one at a time; the second sees the first's answer

ln -sfn /var/lib/pacman/local "$dir/local"
if [ "${1:-}" = now ] || [ -z "$(find "$dir/asked" -mmin -180 2>/dev/null)" ]; then
  rm -f "$dir/db.lck"                  # left by one that was cut off
  if fakeroot -- pacman -Sy --dbpath "$dir" --logfile /dev/null --disable-sandbox >/dev/null 2>&1; then
    touch "$dir/asked"
    # (paru -Qua fails when there's nothing to update, too)
    if command -v paru >/dev/null; then paru -Qua --color never 2>/dev/null > "$dir/aur" || true; fi
  fi
fi
[ -e "$dir/sync/core.db" ] || exit 1

repo=$(pacman -Qu --dbpath "$dir" 2>/dev/null | grep -vc '\[ignored')
aur=0
while read -r name old _; do
  [ "$(pacman -Q "$name" 2>/dev/null)" = "$name $old" ] && aur=$((aur + 1))
done < <(grep -v '\[ignored' "$dir/aur" 2>/dev/null)
echo "$repo $aur"
