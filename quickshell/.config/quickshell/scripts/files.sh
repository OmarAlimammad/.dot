#!/usr/bin/env bash
# The files and folders of your home folder, for the search bar (Menus.qml).
#
#   files.sh list         "<changed>\t<d or f>\t<opened>\t<p or ->\t<path from
#                         home>", newest first. opened: when you last did, 0 =
#                         never (opened.lua; 1 for a folder you cd to: zoxide).
#                         p: it's in a code project (a git repository).
#                         Not what programs fill by themselves (node_modules,
#                         …), nor hidden ones, unless you opened them
#   files.sh open <path>  a folder in yazi, text in nvim, the rest in its app;
#                         prints "browser" if that is the browser
#   files.sh show <path>  its folder in yazi, with it selected

in_terminal() { setsid -f ghostty --working-directory="$1" -e "${@:2}" >/dev/null 2>&1; }
show() { in_terminal "$(dirname -- "$1")" yazi "$1"; }

case "${1:-}" in
  list)
    awk -F'\t' -v OFS='\t' '
      function put(changed, kind, path,    dir, p) {
        dir = path; p = "-"
        while (sub(/\/[^\/]*$/, "", dir)) if (dir in repo) { p = "p"; break }
        print changed, kind, (path in when ? when[path] : 0), p, path
      }
      FILENAME == ARGV[1] { when[$2] = $1; kind[$2] = $3; changed[$2] = $4; next }
      FILENAME == ARGV[2] { if (!($1 in when)) when[$1] = 1; next }
      FILENAME == ARGV[3] { sub(/\/\.git$/, ""); repo[$0]; next }
      $2 == "d" || $2 == "f" { put($1, $2, $3); done[$3] }
      END { for (f in kind) if (!(f in done)) put(changed[f], kind[f], f) }
    ' <(timeout 5 nvim --clean --headless -i NONE -l "$(dirname -- "$0")/opened.lua" 2>/dev/null) \
      <(zoxide query -l 2>/dev/null | sed -n "s#^$HOME/##p") \
      <(find "$HOME" -mindepth 1 -maxdepth 6 \( -name node_modules -o -path "$HOME/go/pkg" \) -prune \
          -o -name .git -printf '%P\n' -prune -o -name '.*' -prune 2>/dev/null) \
      <(find "$HOME" -mindepth 1 \( -name '.*' -o -name node_modules -o -name __pycache__ -o -path "$HOME/go/pkg" \) -prune \
          -o ! -name $'*[\n\t]*' \( -type f -o -type d -o -type l \) -printf '%T@\t%Y\t%P\n' 2>/dev/null) \
      | sort -rn | head -n 30000 ;;
  show) show "$2" ;;
  open)
    f=$2
    [[ -e $f ]] || exit 1
    if [[ -d $f ]]; then in_terminal "$f" yazi "$f"; exit; fi
    # what's in it counts, not its name: .ts is code here, not a video
    type=$(file -Lb --mime-type -- "$f")
    app=$(xdg-mime query default "$type" 2>/dev/null)
    case "$type" in
      text/html | image/* | application/pdf)
        [[ -n $app ]] || app=$(xdg-settings get default-web-browser) ;;
      text/* | application/json | application/javascript | application/x-ndjson | inode/x-empty | */xml)
        in_terminal "$(dirname -- "$f")" nvim "$f"; exit ;;
      video/* | audio/*)
        if [[ -z $app ]] && command -v mpv >/dev/null; then setsid -f mpv -- "$f" >/dev/null 2>&1; exit; fi
        # nothing for it is installed: the browser plays most of them
        [[ -n $app ]] || app=$(xdg-settings get default-web-browser) ;;
      # (zip archives would go to the Minecraft launcher)
      application/zip | application/gzip | application/x-*) app= ;;
    esac
    [[ -n $app ]] || { show "$f"; exit; }
    setsid -f gtk-launch "$app" "$f" >/dev/null 2>&1
    [[ $app == "$(xdg-settings get default-web-browser)" ]] && echo browser
    exit 0 ;;
  *) echo "files.sh list | open <path> | show <path>" >&2; exit 2 ;;
esac
