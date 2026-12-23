#!/usr/bin/env bash
# record.sh — the shell side of the screen recorder (Record.qml), around
# gpu-screen-recorder. The recording runs on its own, not under quickshell, so
# reloading or restarting the bar doesn't end it; what's needed to find it
# again is in $XDG_RUNTIME_DIR/qs-record.
#
#   record.sh start TARGET SOUND INFO   TARGET: a monitor's name, or WxH+X+Y
#                                       SOUND:  none, desktop, mic or both
#                                       INFO:   JSON, handed back by `state`
#   record.sh pause true|false
#   record.sh state     {running, paused, done, since, file, info} (times in ms:
#                       recorded before the last pause, and going since)
#   record.sh stop
#   record.sh wait      until it has ended, however that came about; copies the
#                       file and prints {file, thumb, w, h, seconds}
#   record.sh delete FILE

set -euo pipefail

dir=${XDG_RUNTIME_DIR:-/tmp}/qs-record
saved=$HOME/Videos/Recordings

now() { date +%s%3N; }
running() {
  pid=$(cat "$dir/pid" 2>/dev/null) || return 1
  [[ $(cat "/proc/$pid/comm" 2>/dev/null) == gpu-screen-reco* ]]
}
state() {
  if ! running; then echo '{"running":false}'; return; fi
  read -r done since <"$dir/clock"
  jq -nc --argjson d "$done" --argjson s "$since" --rawfile f "$dir/file" --slurpfile i "$dir/info" \
    '{running: true, paused: ($s == 0), done: $d, since: $s, file: ($f | rtrimstr("\n")), info: $i[0]}'
}
fail() { echo "$1" >&2; exit 1; }

case ${1:-} in
start)
  target=$2 sound=$3 info=$4
  if running; then state; exit; fi
  command -v gpu-screen-recorder >/dev/null ||
    fail "gpu-screen-recorder isn't installed: sudo pacman -S gpu-screen-recorder"

  rm -rf "$dir"
  mkdir -p "$dir" "$saved"
  name=$saved/$(date +%F-%H%M%S) out=$name.mp4 n=2
  while [[ -e $out ]]; do out=$name-$((n++)).mp4; done

  args=(-w "$target")
  # both go in one track: players and websites only play the first one
  case $sound in
    desktop) args+=(-a default_output) ;;
    mic)     args+=(-a default_input) ;;
    both)    args+=(-a "default_output|default_input") ;;
  esac

  # aac, not the default opus: every app and phone plays it in an mp4
  # (a script's background jobs ignore Ctrl + C's signal, which is how it's stopped)
  setsid env --default-signal=INT gpu-screen-recorder "${args[@]}" -f 60 -ac aac -ipc "$dir/sock" -o "$out" \
    </dev/null >"$dir/log" 2>&1 &
  echo $! >"$dir/pid"
  echo "$out" >"$dir/file"
  echo "$info" >"$dir/info"

  for _ in $(seq 60); do
    if [[ -e $out ]]; then echo "0 $(now)" >"$dir/clock"; state; exit; fi
    kill -0 "$!" 2>/dev/null || break
    sleep 0.1
  done
  kill -INT "$!" 2>/dev/null || true
  why=$(grep -iE "error|failed" "$dir/log" | tail -1 || true)
  fail "${why:-the recorder did not start, see $dir/log}"
  ;;

pause)
  running || exit 0
  read -r done since <"$dir/clock"
  gsr-cli -ipc "$dir/sock" set-paused "$2" >/dev/null
  if [[ $2 == true && $since != 0 ]]; then
    echo "$((done + $(now) - since)) 0" >"$dir/clock"
  elif [[ $2 == false && $since == 0 ]]; then
    echo "$done $(now)" >"$dir/clock"
  fi
  state
  ;;

state) state ;;

stop) if running; then kill -INT "$pid"; fi ;;

wait)
  if running; then tail --pid="$pid" -s 0.2 -f /dev/null; fi
  file=$(cat "$dir/file")
  thumb=$dir/$(now).jpg
  ffmpeg -loglevel error -y -i "$file" -frames:v 1 -vf "scale=560:-2" "$thumb" </dev/null ||
    fail "nothing usable was recorded, see $dir/log"
  # a file, not its content: pasting it into a chat or a folder sends the video
  printf 'file://%s\r\n' "$file" | wl-copy --type text/uri-list >/dev/null 2>&1
  ffprobe -v error -select_streams v:0 -show_entries stream=width,height:format=duration -of json "$file" |
    jq -c --arg f "$file" --arg t "$thumb" \
      '{file: $f, thumb: $t, w: .streams[0].width, h: .streams[0].height, seconds: (.format.duration | tonumber)}'
  ;;

delete)
  [[ $2 == "$saved"/*.mp4 ]] && rm -f -- "$2"
  ;;

*)
  echo "usage: record.sh start TARGET SOUND INFO | pause true|false | state | stop | wait | delete FILE" >&2
  exit 1
  ;;
esac
