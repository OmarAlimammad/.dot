pragma Singleton
// Menus.qml — what the menus (Menu.qml) show:
//
//   apps       SUPER + D   a grid of icons; the apps you open most come first,
//                          also in a search. Del hides one: only its full
//                          name finds it then, and Del there brings it back
//   clipboard  SUPER + V   cliphist history, and the selected one in full
//                          beside it; Ctrl + T moves a text to templates
//   templates  SUPER + ,   saved snippets (scripts/templates.sh), the same way:
//                          Enter copies one, Del deletes it
//   emoji      SUPER + .   a grid; copies the emoji, recent ones apart at the
//                          top; fzf does the search
//   keybinds   SUPER + /   the binds of binds.lua in groups (`groups` below)
//
// `qs ipc call menu toggle <mode>` (binds.lua) opens one, or closes it if
// it's the one already open. Each item: { title, search, image, act, action }
// and what its menu needs besides; act() returns true to keep the menu open.
// action = { keys, label, run }: a second thing to do with the selected one
// (Ctrl + T / Del), shown under the preview.

import QtQuick
import Quickshell
import Quickshell.Io
import "highlight.js" as Highlight

Singleton {
  id: root

  property bool open: false
  property string mode: ""            // what it shows; kept while it slides away
  property string query: ""
  readonly property bool loading: mode === "clipboard" ? clip.loading
                                : mode === "templates" ? tpl.loading
                                : mode === "keybinds" ? binds.loading : false
  signal opened()                     // (again): the menu starts over

  function toggle(m) {
    if (open && mode === m) { close(); return }
    settle()
    query = ""
    emoji.found = null
    mode = m
    open = true
    opened()
    if (m === "clipboard") clip.reload()
    if (m === "templates") tpl.reload()
    if (m === "keybinds") binds.reload()
  }
  function close() { open = false }
  // it's off the screen: let go of the list
  function gone() {
    if (open) return
    settle()
    mode = ""; query = ""; emoji.found = null
    clip.forget()
  }
  // What a choice changes in the order (launch counts, recent emoji) waits
  // until the menu is gone, or everything would jump while it slides away.
  property var later: null
  function settle() { const f = later; later = null; if (f) f() }
  // emoji: fzf does the search (5000 of them is too much for JS on every key)
  onQueryChanged: if (mode === "emoji") emoji.search(query.trim())

  readonly property string title: ({
    apps: "Apps", clipboard: "Clipboard", emoji: "Emoji",
    keybinds: "Keybinds", templates: "Templates",
  })[mode] ?? ""
  readonly property string modeIcon: ({
    apps: "\u{f003b}", clipboard: "\u{f0147}", emoji: "\u{f0785}",
    keybinds: "\u{f030c}", templates: "\u{f0169}",
  })[mode] ?? ""
  // each menu's own colour
  readonly property color hue: Theme.bright(Theme.hue[mode] ?? Theme.aqua)
  // its shape: a grid | split (a list and a preview) | keys (groups in columns)
  readonly property string shape: mode === "clipboard" || mode === "templates" ? "split"
                                : mode === "keybinds" ? "keys" : "grid"
  readonly property int width: mode === "apps" ? 544 : mode === "emoji" ? 444 : 744

  readonly property string scripts: Toggles.scripts
  function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd]) }

  // ── search ────────────────────────────────────────────────────────────────
  // Higher is better, -1 = no match: whole-title prefix > word prefix >
  // anywhere in the title > anywhere in the rest > letters in order (a
  // fuzzy match, like fzf's, as the last resort).
  // The lowercased title, its words and the rest are worked out once per
  // item and kept on it, not again on every key.
  function score(item, q) {
    if (q === "") return 0
    if (item._t === undefined) {
      item._t = item.title.toLowerCase()
      item._w = item._t.split(/[\s\-_.]+/)
      item._r = (item.search ?? "").toLowerCase()
    }
    const t = item._t
    const rest = item._r
    if (t.startsWith(q) || item.group?.toLowerCase().startsWith(q)) return 100
    if (item._w.some(w => w.startsWith(q))) return 80
    if (t.includes(q)) return 60
    if (rest.includes(q)) return 40
    let i = 0
    for (const c of t) if (c === q[i]) i++
    return i === q.length ? 20 : -1
  }

  // Equal matches: the app you use most, then the shorter title, then the
  // order they came in.
  readonly property var items: {
    const all = mode === "apps" ? apps
              : mode === "clipboard" ? clip.items
              : mode === "emoji" ? emoji.items
              : mode === "keybinds" ? binds.items
              : mode === "templates" ? tpl.items
              : []
    const q = query.trim().toLowerCase()
    if (q === "") return all
    if (mode === "emoji") return emoji.found ?? all
    const pool = mode === "apps" ? all.concat(hiddenApps.filter(it => it.title.toLowerCase() === q)) : all
    let hits = pool.map((it, i) => ({ it, i, s: score(it, q), u: it.uses ?? 0 }))
                   .filter(x => x.s >= 0)
    // keybinds: letters in order only when there's nothing better
    if (mode === "keybinds" && hits.some(x => x.s > 20)) hits = hits.filter(x => x.s > 20)
    return hits.sort((a, b) => b.s - a.s || b.u - a.u
                            || (a.s === 100 && mode !== "keybinds" ? a.it.title.length - b.it.title.length : 0) || a.i - b.i)
               .map(x => x.it)
  }

  // ── remembered between sessions: launch counts, hidden apps, recent emoji ─
  FileView {
    id: stateFile
    path: Quickshell.statePath("menus.json")
    blockLoading: true
    onAdapterUpdated: writeAdapter()
    // First run: no file yet, write the empty one.
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
    JsonAdapter {
      id: saved
      property var launches: ({})       // they halve every 30 days: habits change
      property real launchesAt: 0       // when that was last worked out (ms)
      property var hidden: []           // app ids
      property var recentEmoji: []
    }
  }

  // ── apps ──────────────────────────────────────────────────────────────────
  readonly property var allApps: {
    const counts = saved.launches
    const hidden = saved.hidden
    return DesktopEntries.applications.values
      .filter(e => !e.noDisplay)
      .map(e => ({
        image: Quickshell.iconPath(e.icon, "application-x-executable"),
        title: e.name,
        search: [e.genericName, e.comment, (e.keywords ?? []).join(" "), e.id].join(" "),
        uses: counts[e.id] ?? 0,
        hidden: hidden.includes(e.id),
        act: () => {
          root.later = () => root.count(e.id)
          // Terminal apps (yazi, nvim, btop…): execute() gives them no
          // terminal, so run them in ghostty, like rofi did.
          // ghostty is told the folder itself: the app starts in your home.
          if (e.runInTerminal)
            Quickshell.execDetached(["ghostty",
              "--working-directory=" + (e.workingDirectory || Quickshell.env("HOME")), "-e"]
              .concat(e.command.filter(a => !/^%[a-zA-Z]$/.test(a))))
          else
            e.execute()
          return false
        },
        action: { keys: ["Del"], label: "hide", run: () => root.hide(e.id, e.name) },
      }))
      .sort((a, b) => b.uses - a.uses || a.title.localeCompare(b.title))
  }
  readonly property var apps: allApps.filter(it => !it.hidden)
  readonly property var hiddenApps: allApps.filter(it => it.hidden)

  // one more launch; the older ones have faded a bit since the last
  function count(id) {
    const now = Date.now()
    const fade = saved.launchesAt > 0 ? Math.pow(0.5, Math.max(0, now - saved.launchesAt) / (30 * 86400000)) : 1
    const c = {}
    for (const k in saved.launches) c[k] = saved.launches[k] * fade
    c[id] = (c[id] ?? 0) + 1
    saved.launches = c
    saved.launchesAt = now
  }
  function hide(id, name) {
    const was = saved.hidden.includes(id)
    saved.hidden = was ? saved.hidden.filter(h => h !== id) : saved.hidden.concat([id])
    Osd.show(was ? "\u{f0208}  " + name + " is back" : "\u{f0209}  " + name + " hidden", -1)
  }

  // ── clipboard (cliphist) ──────────────────────────────────────────────────
  QtObject {
    id: clip
    property var items: []
    property bool loading: false        // the first list since the start is on its way
    property var decoding: []          // thumbnail files being written
    // small PNGs (ffmpeg), not the full screenshots: cheap to draw
    readonly property string thumbs: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-clip-small"

    function reload() { loading = items.length === 0; list.running = true }

    property Process list: Process {
      command: ["cliphist", "list"]
      stdout: StdioCollector {
        onStreamFinished: {
          const out = []
          const images = []
          for (const line of text.split("\n")) {
            const tab = line.indexOf("\t")
            if (tab < 0) continue
            const id = line.substr(0, tab)
            const preview = line.substr(tab + 1)
            const img = preview.match(/^\[\[ binary data (.+?) (png|jpe?g|webp|gif|bmp) (\d+)x(\d+) \]\]$/)
            if (img) images.push(id + ".png")
            const title = img ? "Image " + img[3] + "×" + img[4] : preview.replace(/\s+/g, " ").trim()
            const colour = /^#([0-9a-f]{3}|[0-9a-f]{6})$/i.test(title)
            out.push({
              id: id,
              image: "",                  // set once the thumbnail is on disk
              picture: !!img,
              swatch: colour ? title : "",
              kind: img ? "Image" : colour ? "Colour" : /^https?:\/\/\S+$/.test(title) ? "Link"
                  : title.startsWith("file://") ? "File" : "Text",
              thumb: img ? "file://" + clip.thumbs + "/" + id + ".png" : "",
              title: title,
              detail: img ? img[3] + "×" + img[4] + " · " + img[2].toUpperCase() + " · " + img[1] : "",
              search: "",
              // a copied file (a recording, from a file manager) stays one
              act: () => {
                root.run(`cliphist decode ${id} | wl-copy` + (preview.startsWith("file://") ? " --type text/uri-list" : ""))
                return false
              },
              action: img ? undefined : {
                keys: ["Ctrl", "T"], label: "to templates",
                run: () => tpl.add(id),
              },
            })
          }
          clip.items = out
          clip.loading = false
          // Thumbnails for the 40 newest images, decoded once into /run.
          clip.decoding = images.slice(0, 40)
          if (images.length > 0) {
            clip.decode.command = ["bash", "-c",
              'mkdir -p "$0"; for f in "$@"; do [ -s "$0/$f" ] && continue; ' +
              'cliphist decode "${f%%.*}" | ffmpeg -v error -i - -frames:v 1 ' +
              '-vf "scale=160:96:force_original_aspect_ratio=decrease" -y "$0/$f" ' +
              '|| cliphist decode "${f%%.*}" > "$0/$f"; done',
              clip.thumbs].concat(images.slice(0, 40))
            clip.decode.running = true
          }
        }
      }
    }

    // The selected one in full, for the preview: its text (the first 20 KB),
    // or the picture shrunk to fit. One at a time: moving on while it runs
    // asks again for the latest when it's done.
    property string textId: ""          // whose text this is
    property string text: ""
    property int bytes: 0               // of all of it
    property string pictureId: ""
    readonly property string picture: pictureId === "" ? "" : "file://" + thumbs + "/big-" + pictureId + ".png"
    property var want: null
    function look(it) {
      want = it
      if (!peek.running) start()
    }
    function start() {
      if (!want || want.id === (want.picture ? pictureId : textId)) return
      peek.asked = want.id
      peek.command = ["bash", "-c", want.picture
        ? 'mkdir -p "$0"; f="$0/big-$1.png"; [ -s "$f" ] || { cliphist decode "$1" | ffmpeg -v error -i - -frames:v 1 ' +
          '-vf "scale=w=928:h=736:force_original_aspect_ratio=decrease" -y "$f.tmp.png" && mv "$f.tmp.png" "$f"; } && printf "picture\n%s\n" "$1"'
        : 'printf "text\n%s\n%s\n" "$1" "$(cliphist decode "$1" | wc -c)"; cliphist decode "$1" | head -c 20000',
        thumbs, want.id]
      peek.running = true
    }
    // the menu is gone: neither the text nor the big pictures stay around
    function forget() {
      want = null
      textId = ""; text = ""; pictureId = ""
      Quickshell.execDetached(["bash", "-c", 'rm -f "$0"/big-*.png', thumbs])
    }

    property Process peek: Process {
      property string asked
      stdout: StdioCollector {
        onStreamFinished: {
          if (!clip.want) return
          const m = text.match(/^(picture|text)\n(\d+)\n(?:(\d+)\n)?/)
          if (!m) return
          if (m[1] === "picture") { clip.pictureId = m[2]; return }
          clip.bytes = parseInt(m[3])
          clip.text = text.substr(m[0].length)
          clip.textId = m[2]
        }
      }
      onExited: if (clip.want && clip.want.id !== asked) clip.start()
    }

    property Process decode: Process {
      // The thumbnails are written: show them.
      onExited: clip.items = clip.items.map(it =>
        it.thumb && clip.decoding.some(f => it.thumb.endsWith("/" + f))
          ? Object.assign({}, it, { image: it.thumb }) : it)
    }
  }

  // ── the preview (MenuPreview.qml) of the selected row ─────────────────────
  // The text stays until the next one is read, so moving along doesn't blink.
  property var picked: null
  onPickedChanged: if (picked?.kind && mode === "clipboard") clip.look(picked)
  function size(text) {
    const n = text.replace(/\n+$/, "").split("\n").length
    return n > 1 ? n + " lines" : text.trim().length + " characters"
  }
  // a template's code in colour (highlight.js), worked out once per template
  function coloured(it) {
    if (it._code === undefined) it._code = Highlight.html(it.body, {
      comment: String(Theme.gray), string: String(Theme.greenB), number: String(Theme.purpleB),
      keyword: String(Theme.redB), type: String(Theme.yellowB), call: String(Theme.aquaB),
      directive: String(Theme.orangeB),
    })
    return it._code
  }
  readonly property var preview: {
    const it = picked
    // (switching menus: for a moment it's still the other one's)
    if (!it || (it.kind ?? it.body) === undefined) return { kind: "", detail: "", text: "", picture: "", swatch: "" }
    if (it.body !== undefined)
      return { kind: "Template", detail: it.detail, text: "", code: coloured(it), picture: "", swatch: "" }
    const cut = clip.bytes > 20000
    return {
      kind: it.kind, swatch: it.swatch,
      detail: it.picture ? it.detail
            : clip.textId !== it.id || it.swatch ? ""
            : cut ? Math.round(clip.bytes / 1024) + " KB, the start of it" : size(clip.text),
      text: it.picture ? "" : clip.text,
      picture: it.picture ? (clip.pictureId === it.id ? clip.picture : it.image) : "",
    }
  }

  // ── templates (scripts/templates.sh, ~/.local/share/templates) ────────────
  // Only the text, no names: the preview shows it all, the row the first comment (else the first
  // line that isn't an #include / using / import), search covers it all.
  QtObject {
    id: tpl
    property var items: []
    property bool loading: false
    readonly property string script: Quickshell.shellPath("scripts/templates.sh")
    property var after: null            // what to do when `op` is done

    function reload() { loading = items.length === 0; list.running = true }

    // a clipboard entry (cliphist id) becomes a template
    function add(id) {
      after = out => {
        Osd.show("\u{f0169}  " + (out.trim() === "exists" ? "Already a template" : "Moved to templates"), -1)
        clip.reload()
      }
      op.command = [script, "add", id]
      op.running = true
    }
    function remove(file) {
      after = () => tpl.reload()
      op.command = [script, "delete", file]
      op.running = true
    }

    function heading(text) {
      const lines = text.split("\n")
      const skip = /^\s*($|#\s*(include|pragma|define|import)\b|using\s|import\s|from\s\S+\s+import\b|package\s)/
      for (const l of lines) {
        const m = l.match(/^\s*(?:\/\/+|\/\*+|#(?!\s*(?:include|define|pragma|if|ifn?def|endif|else|undef)\b)|--)\s*(.*?)\s*(?:\*\/)?\s*$/)
        if (m && m[1].replace(/[\s*\/=\-#]/g, "") !== "") return m[1]
      }
      for (const l of lines) if (!skip.test(l)) return l.trim()
      return lines.find(l => l.trim() !== "")?.trim() ?? "(empty)"
    }

    property Process list: Process {
      command: [tpl.script, "list"]
      stdout: StdioCollector {
        onStreamFinished: {
          const out = []
          for (const rec of text.split("\x1e")) {
            const sep = rec.indexOf("\x1f")
            if (sep < 0) continue
            const file = rec.substr(0, sep)
            const body = rec.substr(sep + 1)
            const n = body.replace(/\n$/, "").split("\n").length
            out.push({
              title: tpl.heading(body),
              body: body,
              detail: n + (n === 1 ? " line" : " lines"),
              search: body,
              act: () => {
                Quickshell.execDetached([tpl.script, "copy", file])
                Osd.show("\u{f0169}  Template copied", -1)
                return false
              },
              action: { keys: ["Del"], label: "delete", danger: true, run: () => tpl.remove(file) },
            })
          }
          tpl.items = out
          tpl.loading = false
        }
      }
    }

    property Process op: Process {
      // its output is all in once the stream ends
      stdout: StdioCollector {
        onStreamFinished: {
          const f = tpl.after
          tpl.after = null
          if (f) f(text)
        }
      }
    }
  }

  // ── emoji (emoji.txt: rofi-emoji's list) ─────────────────────────────────────────────
  // Search: `fzf --filter` finds the ones whose name or keywords hold every
  // word typed (exact, any case); rank() puts the best first. One fzf at a
  // time: typing while it runs asks again with the latest text when it's done.
  readonly property int recentEmoji: emoji.recent.length
  QtObject {
    id: emoji
    property var all: []
    property var byChar: ({})
    property var found: null            // fzf's answer; null = none yet
    property string want: ""            // the text fzf should answer
    // the last 20 you used, then all the others
    readonly property var recent: saved.recentEmoji.map(c => byChar[c]).filter(e => e).slice(0, 20)
    readonly property var items: recent.length === 0 ? all : recent.concat(all.filter(e => !recent.includes(e)))

    // name = the text: 0; the text as a whole word of the name: 1; a keyword:
    // 2; the name starts with it: 3; a word of the name does: 4; the rest: 5.
    // Ties keep emoji.txt's order (plain before the skin tones).
    function rank(e, q) {
      const n = e.name
      if (n === q) return 0
      if ((" " + n + " ").includes(" " + q + " ")) return 1
      if (e.kw.includes(q)) return 2
      if (n.startsWith(q)) return 3
      if (n.includes(" " + q)) return 4
      return 5
    }

    function search(q) {
      want = q
      if (q !== "" && !fzf.running) start()
    }
    function start() {
      fzf.asked = want
      fzf.command = ["bash", "-c",
        'fzf --exact -i --filter "$1" --delimiter "\t" --nth 4,5 < "$0" | cut -f1',
        file.path, want]
      fzf.running = true
    }

    property Process fzf: Process {
      property string asked
      stdout: StdioCollector {
        onStreamFinished: {
          const by = emoji.byChar
          const q = emoji.fzf.asked.toLowerCase()
          emoji.found = text.split("\n").map(c => by[c]).filter(e => e)
            .map(e => ({ e, r: emoji.rank(e, q) }))
            .sort((a, b) => a.r - b.r || a.e.idx - b.e.idx)
            .map(x => x.e)
        }
      }
      // typed on while it ran: once more with the latest text
      onExited: if (emoji.want !== "" && emoji.want !== asked) emoji.start()
    }

    property FileView file: FileView {
      path: Quickshell.shellPath("emoji.txt")
      onLoaded: {
        const out = []
        for (const line of text().split("\n")) {
          const f = line.split("\t")
          if (f.length < 4) continue
          const char = f[0]
          out.push({
            icon: char, title: f[3], search: (f[4] ?? "") + " " + f[2],
            idx: out.length, name: f[3].toLowerCase(), kw: (f[4] ?? "").toLowerCase().split(" | "),
            act: () => {
              Quickshell.execDetached(["wl-copy", char])
              const r = [char].concat(saved.recentEmoji.filter(c => c !== char)).slice(0, 27)
              root.later = () => { saved.recentEmoji = r }
              Osd.show(char + "  copied", -1)
              return false
            },
          })
        }
        const by = {}
        for (const e of out) by[e.icon] = e
        emoji.byChar = by
        emoji.all = out
      }
    }
  }

  // ── keybinds (hyprctl binds) ──────────────────────────────────────────────
  // How the list is laid out: groups, in one of two columns each, and rows
  // [ what it does, the keys shown, the binds it stands for ("modmask key",
  // as hyprctl says them) ]. A row shows while one of its binds exists. A bind
  // that no row names lands in "Other" with its own description, so a new one
  // in binds.lua is never missing here; give it a row to put it in its place.
  readonly property var groups: [
    { name: "Open", mods: "SUPER", col: 0, rows: [
      ["Terminal", "A", ["64 A"]],
      ["Apps", "D", ["64 D"]],
      ["File manager", "E", ["64 E"]],
      ["Clipboard", "V", ["64 V"]],
      ["Templates", ",", ["64 COMMA"]],
      ["Emoji", ".", ["64 PERIOD"]],
      ["Settings", "S", ["64 S"]],
      ["Notifications", "M", ["64 M"]],
      ["Calendar", "C", ["64 C"]],
      ["Timer, stopwatch", "T", ["64 T"]],
      ["System", "R", ["64 R"]],
      ["Keybinds", "/", ["64 SLASH"]],
    ] },
    { name: "Windows", mods: "SUPER", col: 1, rows: [
      ["Focus", "H J K L", ["64 H", "64 J", "64 K", "64 L"]],
      ["Close", "Q", ["64 Q"]],
      ["Maximize", "F", ["64 F"]],
      ["Fullscreen", "SHIFT F", ["65 F"]],
      ["Float", "O", ["64 O"]],
      ["Pin", "P", ["64 P"]],
      ["Center column", "X", ["64 X"]],
      ["Stack left / right", "[ ]", ["64 BRACKETLEFT", "64 BRACKETRIGHT"]],
      ["Narrower / wider", "- =", ["64 MINUS", "64 EQUAL"]],
      ["Every column back to 95%", "W", ["64 W"]],
    ] },
    { name: "Workspaces", mods: "SUPER", col: 0, rows: [
      ["Above / below", "U I", ["64 U", "64 I"]],
      ["Go to 1 – 5", "1–5", ["64 1", "64 2", "64 3", "64 4", "64 5"]],
      ["Previous", "Tab", ["64 TAB"]],
      ["Scratchpad", "`", ["64 GRAVE"]],
      ["Overview", "Z", ["64 Z"]],
    ] },
    { name: "Move window", mods: "SUPER + SHIFT", col: 1, rows: [
      ["In its workspace", "H J K L", ["65 H", "65 J", "65 K", "65 L"]],
      ["To workspace above / below", "U I", ["65 U", "65 I"]],
      ["To workspace 1 – 5", "1–5", ["65 1", "65 2", "65 3", "65 4", "65 5"]],
      ["To the scratchpad", "`", ["65 GRAVE"]],
    ] },
    { name: "Capture", mods: "", col: 1, rows: [
      ["Screenshot", "Print", ["0 PRINT"]],
      ["Record the screen, stop", "SHIFT Print", ["1 PRINT"]],
    ] },
    { name: "Shell", mods: "SUPER", col: 0, rows: [
      ["Lock", "Esc", ["64 ESCAPE"]],
      ["Night light", "CTRL N", ["68 N"]],
      ["Caffeine", "CTRL C", ["68 C"]],
      ["Dismiss notification", "N", ["64 N"]],
      ["Bring it back", "SHIFT N", ["65 N"]],
      ["Show / hide the bar", "B", ["64 B"]],
    ] },
    { name: "Mouse", mods: "SUPER", col: 1, rows: [
      ["Move a window", "left drag", ["64 mouse:272"]],
      ["Resize a window", "right drag", ["64 mouse:273"]],
      ["Workspace above / below", "wheel", ["64 mouse_up", "64 mouse_down"]],
      ["Take the window along", "SHIFT wheel", ["65 mouse_up", "65 mouse_down"]],
      ["Zoom the screen", "CTRL wheel", ["68 mouse_up", "68 mouse_down"]],
      ["Next / previous window", "wheel←→", ["64 mouse_right", "64 mouse_left"]],
      ["Focus column left / right", "thumb", ["64 mouse:275", "64 mouse:276"]],
      ["Move column left / right", "SHIFT thumb", ["65 mouse:275", "65 mouse:276"]],
    ] },
    { name: "Media keys", mods: "", col: 0, rows: [
      ["Volume", "Vol− Vol+", ["0 XF86AudioLowerVolume", "0 XF86AudioRaiseVolume"]],
      ["Mute", "Mute", ["0 XF86AudioMute"]],
      ["Mute microphone", "MicMute", ["0 XF86AudioMicMute"]],
      ["Brightness", "Bri− Bri+", ["0 XF86MonBrightnessDown", "0 XF86MonBrightnessUp"]],
      ["Play / pause", "Play", ["0 XF86AudioPlay", "0 XF86AudioPause"]],
      ["Previous / next track", "Prev Next", ["0 XF86AudioPrev", "0 XF86AudioNext"]],
    ] },
  ]

  QtObject {
    id: binds
    property var items: []
    property bool loading: false
    function reload() { loading = items.length === 0; proc.running = true }

    // the keys of a bind that has no row
    function keysOf(b) {
      const nice = { mouse_down: "wheel ↓", mouse_up: "wheel ↑", mouse: "mouse",
                     PERIOD: ".", SLASH: "/", grave: "`", ESCAPE: "Esc", RETURN: "Enter",
                     SPACE: "Space", minus: "-", equal: "=", COMMA: "," }
      const m = b.modmask
      const keys = []
      if (m & 64) keys.push("SUPER")
      if (m & 4) keys.push("CTRL")
      if (m & 8) keys.push("ALT")
      if (m & 1) keys.push("SHIFT")
      let k = b.key.startsWith("mouse:") ? "mouse " + b.key.substr(6) : (nice[b.key] ?? b.key)
      if (k.startsWith("XF86")) k = k.substr(4)
      keys.push(k)
      return keys
    }

    property Process proc: Process {
      command: ["hyprctl", "binds", "-j"]
      stdout: StdioCollector {
        onStreamFinished: {
          binds.loading = false
          let list = []
          try { list = JSON.parse(text) } catch (e) { return }
          const left = new Map()
          for (const b of list) if (b.has_description) left.set((b.modmask + " " + b.key).toLowerCase(), b)
          const out = []
          for (const g of root.groups)
            for (const [title, keys, ids] of g.rows) {
              const mine = ids.map(id => left.get(id.toLowerCase())).filter(b => b)
              if (mine.length === 0) continue
              for (const id of ids) left.delete(id.toLowerCase())
              out.push({ title, keys: keys.split(" "), group: g.name, mods: g.mods, col: g.col,
                         // the full descriptions and "super + shift h" find it too
                         search: [g.name, g.mods, keys].concat(mine.map(b => b.description),
                                 mine.map(b => binds.keysOf(b).join(" + "))).join(" "),
                         act: () => false })
            }
          for (const b of left.values())
            out.push({ title: b.description, keys: binds.keysOf(b), group: "Other", mods: "", col: 1,
                       search: binds.keysOf(b).join(" + "), act: () => false })
          binds.items = out
        }
      }
    }
  }
}
