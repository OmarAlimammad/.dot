#!/usr/bin/env bash
# What's in a file or a copied thing, for the right half of the menu
# (PreviewPart.qml).
#
#   preview.sh file <path>          the path is a full one
#   preview.sh clip <id> <picture | text>      an entry of cliphist
#
# Prints one line, "<kind>\t<bytes>\t<changed>\t<width>\t<height>\t<more>\t<picture>",
# then the text, if it has one. kind: picture, page (a PDF's first), text, folder, none.
# more: a video's length, a PDF's pages, what's in a folder.
# Pictures it had to make are kept in /run, the last 40.

dir=${XDG_RUNTIME_DIR:-/tmp}/qs-preview
umask 077
mkdir -p "$dir"

# Moved on to another row meanwhile (SIGTERM): what's being made isn't needed
child= new=
trap '[[ -n $child ]] && kill "$child" 2>/dev/null; rm -f "$new"; exit 1' TERM
run() { timeout 6 "$@" 2>/dev/null </dev/null & child=$!; wait "$child"; local code=$?; child=; return $code; }

say() { local IFS=$'\t'; printf '%s\n' "$*"; }
# the start is enough: no control characters, tabs four wide, nothing that isn't UTF-8
start() { head -c 24000 | iconv -c -f UTF-8 -t UTF-8 2>/dev/null | tr -d '\000-\010\013-\037\177' | expand -t 4 | head -n 400; }
size_of() { file -Lb -- "$1" | grep -oE '[0-9]{1,5} ?x ?[0-9]{1,5}' | tail -n 1 | sed -E 's/ ?x ?/\t/'; }
# make <name> <command …>: the command writes the file it's given last
make() {
  local out=$dir/$1; shift
  if [[ ! -s $out ]]; then
    new=$dir/.$$.${out##*.}
    run "$@" "$new" && [[ -s $new ]] && mv -f "$new" "$out"
    rm -f "$new"; new=
    find "$dir" -maxdepth 1 -type f ! -name '.*' -printf '%T@\t%p\n' | sort -rn | tail -n +41 | cut -f2- | xargs -rd '\n' rm -f
  fi
  [[ -s $out ]] && made=$out
}

file_() {
  local f=$1 type bytes changed key w= h= more= made=
  [[ -f $f || -d $f ]] || { say none; return; }
  IFS=$'\t' read -r bytes changed < <(stat -Lc $'%s\t%Y' -- "$f")
  if [[ -d $f ]]; then
    local all; all=$(find "$f/" -mindepth 1 -maxdepth 1 ! -name '.*' ! -name $'*\n*' -printf '%Y\t%f\n' 2>/dev/null | sort -t $'\t' -k 2f)
    say folder "$bytes" "$changed" '' '' "$(grep -c . <<<"$all")" ''
    { grep $'^d\t' <<<"$all" | sed 's/$/\//'; grep -v $'^d\t' <<<"$all"; } | cut -f2- | start
    return
  fi
  type=$(file -Lb --mime-type -- "$f")
  key=$(printf '%s' "$f $changed" | md5sum | cut -c1-20)
  case $type in
    image/png | image/jpeg | image/webp | image/gif | image/bmp | image/svg+xml)
      IFS=$'\t' read -r w h < <([[ $type == image/svg+xml ]] || size_of "$f")
      say picture "$bytes" "$changed" "$w" "$h" '' "$f" ;;
    application/pdf)
      # (pdftoppm puts the .jpg there itself)
      page() { pdftoppm -f 1 -l 1 -scale-to-x 736 -scale-to-y -1 -jpeg -singlefile "$1" "${2%.jpg}"; }
      export -f page
      more=$(timeout 3 pdfinfo -- "$f" 2>/dev/null | sed -n 's/^Pages: *//p')
      make "$key.jpg" bash -c 'page "$1" "$2"' - "$f"
      say "$([[ -n $made ]] && echo page || echo none)" "$bytes" "$changed" '' '' "$more" "$made" ;;
    video/* | audio/* | image/*)
      # a moment in: the first frame is often black. Music: its cover
      more=$(timeout 3 ffprobe -v error -show_entries format=duration -of csv=p=0 -- "$f" 2>/dev/null)
      shoot() { ffmpeg -v error -ss "$1" -i "file:$2" -an -frames:v 1 -vf "scale='min(736,iw)':-2" -y "$3"; }
      export -f shoot
      [[ $type == video/* ]] && make "$key.jpg" bash -c 'shoot "$@"' - 2 "$f"
      [[ -n $made ]] || make "$key.jpg" bash -c 'shoot "$@"' - 0 "$f"
      [[ $type == image/* ]] && more=
      say "$([[ -n $made ]] && echo picture || echo none)" "$bytes" "$changed" '' '' "$more" "$made" ;;
    text/* | application/json | application/javascript | application/x-ndjson | inode/x-empty | */xml | application/x-shellscript)
      say text "$bytes" "$changed" '' '' '' ''
      start <"$f" ;;
    *) say none "$bytes" "$changed" '' '' '' '' ;;
  esac
}

clip() {
  local id=$1 made= w= h= text
  [[ $id =~ ^[0-9]+$ ]] || exit 2
  if [[ $2 == picture ]]; then
    shoot() { cliphist decode "$1" | ffmpeg -v error -i - -frames:v 1 -vf "scale='min(736,iw)':-2" -y "$2"; }
    export -f shoot
    # (cliphist starts counting again when it's wiped: the entry's start is part of the name)
    make "clip-$id-$(cliphist decode "$id" | head -c 65536 | md5sum | cut -c1-12).png" bash -c 'shoot "$@"' - "$id"
    [[ -n $made ]] && IFS=$'\t' read -r w h < <(size_of "$made")
    say "$([[ -n $made ]] && echo picture || echo none)" '' '' "$w" "$h" '' "$made"
    return
  fi
  text=$(cliphist decode "$id" 2>/dev/null | tr -d '\000' | head -c 24000)
  # one copied file: what's in it
  if [[ $text == file://* && $(wc -l <<<"$text") -eq 1 ]]; then
    local path=${text#file://}; path=${path%$'\r'}; path=${path//\\/\\\\}
    path=$(printf '%b' "${path//%/\\x}")
    [[ -e $path ]] && { file_ "$path"; return; }
  fi
  say text '' '' '' '' '' ''
  start <<<"$text"
}

case ${1:-} in
  file) file_ "$2" ;;
  clip) clip "$2" "${3:-text}" ;;
  *) echo "preview.sh file <path> | clip <id> <picture|text>" >&2; exit 2 ;;
esac
