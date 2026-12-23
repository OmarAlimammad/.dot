pragma Singleton
// Menus.qml — what the menus (Menu.qml) show:
//
//   apps       SUPER + D   app launcher; the apps you open most come first
//   clipboard  SUPER + V   cliphist history, with thumbnails for images;
//                          Ctrl + T moves the selected text to templates
//   templates  SUPER + ,   saved snippets (scripts/templates.sh): Enter
//                          copies one, Del deletes it
//   emoji      SUPER + .   a grid; copies the emoji, recent ones first;
//                          fzf does the search
//   keybinds   SUPER + /   every bind with a description (from binds.lua)
//
// `qs ipc call menu toggle <mode>` (binds.lua) opens one, or closes it if
// it's the one already open. Each item: { icon, image, title, sub, right,
// keys, on, act, action }; act() returns true to keep the menu open.
// action = { keys, label, run }: a second thing to do with the selected row
// (Ctrl + T / Del), shown on that row.

import QtQuick
import Quickshell
import Quickshell.Io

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
  function gone() { if (!open) { mode = ""; query = ""; emoji.found = null } }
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
  readonly property bool grid: mode === "emoji"
  readonly property int width: mode === "keybinds" ? 720 : 520
  readonly property int lines: mode === "keybinds" ? 14 : 8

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
    if (t.startsWith(q)) return 100 - t.length / 100
    if (item._w.some(w => w.startsWith(q))) return 80
    if (t.includes(q)) return 60
    if (rest.includes(q)) return 40
    let i = 0
    for (const c of t) if (c === q[i]) i++
    return i === q.length ? 20 : -1
  }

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
    return all.map(it => ({ it, s: score(it, q) }))
              .filter(x => x.s >= 0)
              .sort((a, b) => b.s - a.s)
              .map(x => x.it)
  }

  // ── remembered between sessions: launch counts, recent emoji ──────────────
  FileView {
    id: stateFile
    path: Quickshell.statePath("menus.json")
    blockLoading: true
    onAdapterUpdated: writeAdapter()
    // First run: no file yet, write the empty one.
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
    JsonAdapter {
      id: saved
      property var launches: ({})
      property var recentEmoji: []
    }
  }

  // ── apps ──────────────────────────────────────────────────────────────────
  readonly property var apps: {
    const counts = saved.launches
    return DesktopEntries.applications.values
      .filter(e => !e.noDisplay)
      .map(e => ({
        icon: "", image: Quickshell.iconPath(e.icon, "application-x-executable"),
        title: e.name, sub: e.genericName || e.comment || "",
        search: [e.genericName, e.comment, (e.keywords ?? []).join(" "), e.id].join(" "),
        uses: counts[e.id] ?? 0,
        act: () => {
          const c = Object.assign({}, saved.launches)
          c[e.id] = (c[e.id] ?? 0) + 1
          saved.launches = c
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
      }))
      .sort((a, b) => b.uses - a.uses || a.title.localeCompare(b.title))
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
            out.push({
              icon: img ? "\u{f02e9}" : "\u{f0147}",
              image: "",                  // set once the thumbnail is on disk
              thumb: img ? "file://" + clip.thumbs + "/" + id + ".png" : "",
              title: img ? "Image " + img[3] + "×" + img[4] : preview.replace(/\s+/g, " ").trim(),
              sub: img ? img[2].toUpperCase() + " · " + img[1] : "",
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

    property Process decode: Process {
      // The thumbnails are written: show them.
      onExited: clip.items = clip.items.map(it =>
        it.thumb && clip.decoding.some(f => it.thumb.endsWith("/" + f))
          ? Object.assign({}, it, { image: it.thumb }) : it)
    }
  }

  // ── templates (scripts/templates.sh, ~/.local/share/templates) ────────────
  // Only the text, no names: the row shows the first comment (else the first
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
              icon: "\u{f0169}", image: "",
              title: tpl.heading(body),
              sub: n + (n === 1 ? " line" : " lines"),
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
  QtObject {
    id: emoji
    property var all: []
    property var byChar: ({})
    property var found: null            // fzf's answer; null = none yet
    property string want: ""            // the text fzf should answer
    readonly property var items: {
      const recent = saved.recentEmoji
      if (recent.length === 0) return all
      const first = recent.map(c => byChar[c]).filter(e => e)
      return first.concat(all.filter(e => !recent.includes(e.icon)))
    }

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
            icon: char, image: "", title: f[3], sub: f[1], search: (f[4] ?? "") + " " + f[2],
            idx: out.length, name: f[3].toLowerCase(), kw: (f[4] ?? "").toLowerCase().split(" | "),
            act: () => {
              Quickshell.execDetached(["wl-copy", char])
              const r = [char].concat(saved.recentEmoji.filter(c => c !== char)).slice(0, 27)
              saved.recentEmoji = r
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
  QtObject {
    id: binds
    property var items: []
    property bool loading: false
    function reload() { loading = items.length === 0; proc.running = true }

    property Process proc: Process {
      command: ["hyprctl", "binds", "-j"]
      stdout: StdioCollector {
        onStreamFinished: {
          binds.loading = false
          let list = []
          try { list = JSON.parse(text) } catch (e) { return }
          const nice = { mouse_down: "wheel ↓", mouse_up: "wheel ↑", mouse: "mouse",
                         PERIOD: ".", SLASH: "/", grave: "`", ESCAPE: "Esc", RETURN: "Enter",
                         SPACE: "Space", minus: "-", equal: "=", COMMA: "," }
          binds.items = list.filter(b => b.has_description).map(b => {
            const m = b.modmask
            const keys = []
            if (m & 64) keys.push("SUPER")
            if (m & 4) keys.push("CTRL")
            if (m & 8) keys.push("ALT")
            if (m & 1) keys.push("SHIFT")
            let k = b.key.startsWith("mouse:") ? "mouse " + b.key.substr(6) : (nice[b.key] ?? b.key)
            if (k.startsWith("XF86")) k = k.substr(4)
            keys.push(k)
            return { icon: "", image: "", title: b.description, sub: "", keys: keys,
                     search: keys.join(" "), act: () => false }
          })
        }
      }
    }
  }
}
