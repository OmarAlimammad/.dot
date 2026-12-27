pragma Singleton
// Menus.qml — what the menu (Menu.qml) shows. One menu, with a section for
// each kind of thing; the keys open it at one of them:
//
//   all        SUPER + D   everything. Opened: the apps you use most and the
//                          windows that are open. Typing finds apps, windows,
//                          panels, toggles, power, window commands (`things`),
//                          emoji, templates, files and clipboard; it does sums
//                          (calc.js) and starts timers ("10m tea"); last, the web
//   apps       "app"       a grid of icons; the apps you open most come first,
//                          also in a search. Del hides one: only its full
//                          name finds it then, and Del there brings it back
//   files      "file"      the files and folders of your home folder
//                          (scripts/files.sh), newest first until you type;
//                          Ctrl + Enter shows one in its folder
//   clipboard  SUPER + V   cliphist history, and the selected one in full
//              "clip"      beside it; Ctrl + T moves a text to templates
//   templates  "temp"      saved snippets (scripts/templates.sh), the same way:
//                          Enter copies one, Del deletes it
//   emoji      "emoji"     a grid; copies the emoji, recent ones apart at the
//                          top; fzf does the search
//   keybinds   "keys"      the binds of binds.lua in groups (`groups` below)
//
// A section's word, typed in `all`, puts it first: Enter or Tab goes in, and
// Backspace on an empty search comes back.
//
// `qs ipc call menu toggle <mode>` (binds.lua) opens one, or closes it if
// it's the one already open. Each item: { title, search, act, action } and what
// its section needs besides; act() returns true to keep the menu open.
// action = { keys, label, run }: a second thing to do with the selected one
// (Ctrl + T / Del), in the bottom line. In `all` also: glyph or image, hue,
// alias (other names it's found by), note, keys, state, verb (what Enter does).

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "calc.js" as Calc
import "highlight.js" as Highlight

Singleton {
  id: root

  property bool open: false
  property string mode: ""            // what it shows; kept while it slides away
  property string query: ""
  readonly property bool loading: mode === "clipboard" ? clip.loading
                                : mode === "templates" ? tpl.loading
                                : mode === "keybinds" ? binds.loading
                                : mode === "files" ? files.loading : false
  signal opened()                     // (again): the menu starts over

  function toggle(m) {
    if (open && mode === m) close()
    else enter(m)
  }
  // open it there, or go there while it's open
  function enter(m) {
    if (!open) { Cols.ask(); Toggles.refresh(); look() }
    settle()
    confirming = ""
    binds.pressing = ""
    query = ""
    emoji.found = null
    mode = m
    open = true
    opened()
    if (m === "clipboard" || m === "all") clip.reload()
    if (m === "templates" || m === "all") tpl.reload()
    if (m === "files" || m === "all") files.reload()
    if (m === "keybinds" || m === "all") binds.reload()
  }
  function close() { open = false }
  // it's off the screen: let go of the list
  function gone() {
    if (open) return
    binds.pressed()
    settle()
    mode = ""; query = ""; emoji.found = null
    clip.forget()
  }
  // What a choice changes in the order (launch counts, recent emoji) waits
  // until the menu is gone, or everything would jump while it slides away.
  property var later: null
  function settle() { const f = later; later = null; if (f) f() }
  // emoji: fzf does the search (5000 of them is too much for JS on every key)
  onQueryChanged: {
    confirming = ""
    const q = query.trim()
    if (mode === "emoji") emoji.search(q)
    else if (mode === "all") {
      if (q.length > 1) emoji.search(q)
      else { emoji.want = ""; emoji.found = null }
    }
  }

  readonly property var sections: [
    { mode: "apps", title: "Apps", word: "app", glyph: "\u{f003b}", keys: [] },
    { mode: "files", title: "Files", word: "file", glyph: "\u{f0214}", keys: [] },
    { mode: "clipboard", title: "Clipboard", word: "clip", glyph: "\u{f0147}", keys: ["SUPER", "V"] },
    { mode: "templates", title: "Templates", word: "temp", glyph: "\u{f0169}", keys: [] },
    { mode: "emoji", title: "Emoji", word: "emoji", glyph: "\u{f0785}", keys: [] },
    { mode: "keybinds", title: "Keybinds", word: "keys", glyph: "\u{f030c}", keys: [] },
  ]
  readonly property var section: sections.find(x => x.mode === mode) ?? null
  readonly property string title: section?.title ?? ""
  readonly property string modeIcon: section?.glyph ?? "\u{f0349}"
  // each menu's own colour
  readonly property color hue: Theme.bright(Theme.hue[mode] ?? Theme.aqua)
  // its shape: a grid | split (a list and a preview) | keys (groups in
  // columns) | home (the opening view: apps, windows) | list (what a search finds)
  readonly property string shape: mode === "clipboard" || mode === "templates" ? "split"
                                : mode === "keybinds" ? "keys"
                                : mode === "apps" || mode === "emoji" ? "grid"
                                : mode === "all" && query.trim() === "" ? "home" : "list"
  readonly property int homeApps: 6

  readonly property string scripts: Toggles.scripts
  function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd]) }

  // ── search ────────────────────────────────────────────────────────────────
  // Higher is better, -1 = no match: whole-title prefix > word prefix >
  // anywhere in the title > anywhere in the rest > letters in order (a
  // fuzzy match, like fzf's, as the last resort).
  // The lowercased title, its words and the rest are worked out once per
  // item and kept on it, not again on every key.
  // Other names it goes by (alias) count like the title.
  function score(item, q) {
    let best = scoreTitle(item, q)
    for (const a of item.alias ?? []) {
      if (best >= 100) break
      best = Math.max(best, a.startsWith(q) ? 90 : a.includes(" " + q) ? 80 : 0)
    }
    return best
  }
  function scoreTitle(item, q) {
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
    if (mode === "all") return query.trim() === "" ? apps.slice(0, homeApps).concat(windows) : everything(query.trim())
    if (mode === "files") return files.find(query, 100).map(files.row)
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
        entry: e, rank: 0, note: "app", hue: "apps",
        // already open: go to it (its last window, but not the one you're in)
        act: () => {
          const w = root.windowOf(e)
          if (!w) return root.launch(e)
          root.later = () => root.count(e.id)
          root.jump(w)
          return false
        },
        fresh: () => root.launch(e),
        action: { keys: ["Del"], label: "hide", run: () => root.hide(e.id, e.name) },
      }))
      .sort((a, b) => b.uses - a.uses || a.title.localeCompare(b.title))
  }
  function launch(e) {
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

  // ── the open windows (Cols.qml has them) ──────────────────────────────────
  // The last one you were in comes first; the one you're in isn't in `windows`.
  // Looked at when the menu opens, and again only when something really
  // changed: a new list builds the rows again, and titles change all the time.
  property var wins: []                  // { address, title, name, icon, ws, wsName, here }
  readonly property var windows: wins.filter(w => !w.here).map(w => ({
    title: w.title, search: w.name, image: w.icon, glyph: "\u{f05af}", hue: "apps", rank: 3, verb: "go to it", address: w.address,
    note: w.wsName === "scratch" ? "scratchpad" : "workspace " + w.wsName,
    act: () => { root.jump(w); return false },
  }))
  function look() {
    const ws = Hyprland.focusedWorkspace?.name ?? ""
    const list = Cols.windows.slice().sort((a, b) => Cols.when(b) - Cols.when(a))
    const here = list.find(w => w.workspace.name === ws)?.address
    const out = list.map(w => {
      const title = (Cols.titles[w.address] ?? w.title).replace(/^[✳✻✽⠀-⣿·✢✶\s]+/, "").trim()
      const term = /ghostty/i.test(w.class)
      const name = term ? Cols.program(Cols.titles[w.address] ?? w.title) : w.class.toLowerCase()
      const e = Sys.entry(name) ?? Sys.entry(w.class)
      const app = e?.name ?? w.class
      return {
        address: w.address, name: name || w.class.toLowerCase(), here: w.address === here,
        // "Fenwick tree - Brave": the icon says Brave already
        title: (title.endsWith(" - " + app) ? title.slice(0, -3 - app.length) : title) || app,
        icon: Quickshell.iconPath(e?.icon ?? w.class, "application-x-executable"),
        ws: w.workspace.id, wsName: w.workspace.name,
      }
    })
    if (JSON.stringify(out) !== JSON.stringify(wins)) wins = out
  }
  Connections {
    target: root.open ? Cols : null
    function onWindowsChanged() { root.look() }
  }
  // an app's window: by the class it says it has, its id, or its program
  function windowOf(e) {
    if (!e) return null
    const names = [e.startupClass, e.id, e.id.split(".").pop(), e.runInTerminal ? (e.command[0] ?? "").split("/").pop() : ""]
                    .filter(n => n).map(n => n.toLowerCase())
    return wins.find(w => !w.here && names.includes(w.name)) ?? null
  }
  // go() in helpers.lua: the workspace switch looks right from the scratchpad too
  function jump(w) {
    const to = w.wsName === "scratch" ? "SCRATCH" : w.ws > 0 ? String(w.ws) : ""
    const go = to !== "" && w.wsName !== Hyprland.focusedWorkspace?.name ? "go(" + to + ") " : ""
    Quickshell.execDetached(["hyprctl", "eval", go + 'hl.dispatch(hl.dsp.focus({ window = "address:' + w.address + '" }))'])
  }

  // ── what else there is to find ────────────────────────────────────────────
  property string confirming: ""         // asks for a second Enter: its key
  Timer { running: root.confirming !== ""; interval: 4000; onTriggered: root.confirming = "" }

  // the menu goes first: some of them look at what's open
  function thing(id, title, glyph, hue, alias, verb, run, more) {
    return Object.assign({
      key: id, title: title, glyph: glyph, hue: hue, alias: alias, verb: verb, rank: 2,
      uses: saved.launches["do:" + id] ?? 0,
      act: () => { root.close(); root.later = () => root.count("do:" + id); run(); return false },
    }, more ?? {})
  }
  function flip(id, title, glyph, hue, alias, on, run, keys) {
    return thing(id, title, glyph, hue, alias, on ? "turn off" : "turn on", run, { state: on ? "on" : "off", keys: keys ?? [], note: "toggle" })
  }
  readonly property var things: {
    const panel = (id, title, glyph, hue, alias, run, keys) => thing(id, title, glyph, hue, alias, "open", run, { keys: keys ?? [], note: "panel" })
    return [
      panel("settings", "Settings", "\u{f0493}", "keybinds", ["control panel", "preferences"], () => Settings.toggle(), ["SUPER", "S"]),
      panel("wifi", "Wi-Fi", "\u{f05a9}", "wifi", ["wifi", "internet", "network"], () => Settings.toggle("wifi")),
      panel("bluetooth", "Bluetooth", "\u{f00af}", "bluetooth", ["headphones"], () => Settings.toggle("bluetooth")),
      panel("output", "Sound output", "\u{f04c3}", "volume", ["audio output", "speakers", "headphones", "volume"], () => Settings.toggle("output")),
      panel("input", "Microphone", "\u{f036c}", "mic", ["mic", "sound input", "audio input"], () => Settings.toggle("input")),
      panel("calendar", "Calendar", "\u{f00ed}", "clock", ["events", "reminders", "date"], () => Cal.toggle(false)),
      panel("timer", "Timer", "\u{f051b}", "timer", ["countdown"], () => Chrono.show("timer")),
      panel("stopwatch", "Stopwatch", "\u{f13ab}", "stopwatch", [], () => Chrono.show("stopwatch")),
      panel("system", "System", "\u{f04c5}", "cpu", ["processor", "cpu", "memory", "ram", "temperature", "disk", "updates", "task manager"], () => Sys.toggle()),
      panel("notifs", "Notifications", "\u{f009a}", "notifs", ["history"], () => { Notifs.panelOpen = true }),

      flip("dnd", "Do not disturb", "\u{f009b}", "dnd", ["dnd", "silent", "mute notifications"], Notifs.dnd, () => Notifs.toggleDnd()),
      flip("caffeine", "Caffeine", "\u{f0176}", "caffeine", ["stay awake", "keep awake"], Toggles.caffeine, () => Toggles.toggleCaffeine()),
      flip("night", "Night light", "\u{f0594}", "night", ["blue light"], Toggles.night, () => Toggles.toggleNight()),
      flip("gray", "Grayscale", "\u{f0301}", "grayscale", ["greyscale", "black and white"], Toggles.grayscale, () => Toggles.toggleGrayscale()),
      flip("bar", "Bar", "\u{f035c}", "layout", ["show bar", "hide bar", "top bar"], Toggles.bar, () => Toggles.toggleBar()),
      thing("layout", "Layout", "\u{f056c}", "layout", ["scrolling", "dwindle", "tiling"], "switch", () => Toggles.toggleLayout(), { state: Toggles.layout, note: "toggle" }),

      thing("shot", "Screenshot", "\u{f0100}", "apps", ["capture", "print screen"], "take it", () => Shot.take(false, true), { keys: ["Print"], note: "capture" }),
      thing("record", Record.running ? "Stop recording" : "Record the screen", "\u{f044a}", "record", ["recording", "screen recorder", "video"],
            Record.running ? "stop it" : "record", () => { if (Record.running) Record.stop(); else Shot.take(true, true) }, { keys: ["SHIFT", "Print"], note: "capture" }),
    ].concat(Chrono.ringing ? [
      // "timer" finds this first while one rings
      thing("ring", "Stop the timer", "\u{f051f}", "timer", ["timer", "ringing", "alarm"], "stop it", () => Chrono.stopRinging(), { uses: 1e6, word: "timer", note: "timer" }),
    ] : []).concat(Settings.powerItems.map(p => {
      const names = { lock: ["lock screen"], suspend: ["sleep"], logout: ["logout", "sign out", "exit"],
                      reboot: ["restart"], shutdown: ["shutdown", "power off", "poweroff", "turn off"] }[p.key]
      const it = thing(p.key, p.title, p.icon, "power", names, p.title.toLowerCase(), () => Settings.power(p.key, p.cmd, false),
                       { keys: p.key === "lock" ? ["SUPER", "Esc"] : [], note: "power" })
      if (!p.confirm) return it
      const run = it.act
      // not on the first Enter: it would be too easy to get there by mistake
      it.act = () => {
        if (root.confirming === p.key) { root.confirming = ""; return run() }
        root.confirming = p.key
        return true
      }
      return it
    }))
  }
  readonly property var doors: sections.map(x => ({
    title: x.title, glyph: x.glyph, hue: x.mode, word: x.word, keys: x.keys, note: "section", verb: "open", rank: 1,
    section: x.mode, act: () => { root.enter(x.mode); return true },
  }))
  // window commands: the binds that are one key, from these groups
  readonly property var commands: binds.items.filter(b => b.run && ["Windows", "Workspaces", "Move window"].includes(b.group)).map(b => ({
    title: b.group === "Move window" ? "Move window " + b.title.toLowerCase().replace(/^to /, "to ") : b.title, alias: ["window " + b.title.toLowerCase()],
    glyph: "\u{f05b2}", hue: "keybinds", keys: b.mods.split(" + ").concat(b.keys).filter(k => k), note: "window", verb: "do it", rank: 4,
    act: b.act,
  }))

  readonly property color plain: Theme.textMid
  function hueOf(it) { return !it ? hue : it.hue ? Theme.bright(Theme.hue[it.hue] ?? Theme.aqua) : plain }

  function everything(text) {
    const q = text.toLowerCase()
    const out = []

    const sum = Calc.sum(q)
    if (sum !== null) out.push({
      title: Calc.shown(sum), glyph: "\u{f00ec}", hue: "clipboard", note: "sum", verb: "copy",
      act: () => { root.copied(Calc.number(sum)); return false },
    })
    // "10m tea" is a timer for sure; "7 zip" may be something else: further down
    const time = sum === null ? Chrono.parse(text) : null
    const timer = time ? {
      title: "Timer, " + Chrono.words(time.ms) + (time.name ? ": " + time.name : ""), glyph: "\u{f051b}", hue: "timer", note: "timer", verb: "start",
      act: () => { Chrono.start(text); Osd.show("\u{f051b}  " + Chrono.words(time.ms) + (time.name ? " · " + time.name : ""), -1); return false },
    } : null
    const sure = /^\d+([.,]\d+)?$|^\d+:|^\d+([.,]\d+)?\s*(h|m|s|hours?|hrs?|minutes?|mins?|seconds?|secs?)(?![a-z])/.test(q)
    if (timer && sure) out.push(timer)

    // apps, sections, everything you can do, windows: the best match first
    const pool = apps.concat(hiddenApps.filter(it => it.title.toLowerCase() === q), doors, things, windows, commands)
    let hits = pool.map((it, i) => ({ it, i, u: it.uses ?? 0,
                                      s: it.word === q ? 120 : it.title.toLowerCase() === q ? 110 : score(it, q) }))
                   .filter(x => x.s >= (x.it.entry ? 0 : 60))
    // (letters in order, or a word in an app's description: only to fill up)
    hits.sort((a, b) => b.s - a.s || b.u - a.u || a.it.rank - b.it.rank || (a.s === 100 ? a.it.title.length - b.it.title.length : 0) || a.i - b.i)
    // a window its app already goes to doesn't need a line of its own
    const there = hits.filter(x => x.it.entry && x.s >= 60).map(x => windowOf(x.it.entry)?.address)
    const good = hits.filter(x => x.s >= 60 && !(x.it.address && there.includes(x.it.address)))

    const faces = q.length < 2 ? [] : (emoji.found ?? []).filter(e => emoji.rank(e, q) < 5 && !/[\u{1f3fb}-\u{1f3ff}]/u.test(e.icon)).slice(0, 10)
    const codes = tpl.items.map(it => ({ it, s: scoreTitle(it, q) })).filter(x => x.s >= 60)
                     .sort((a, b) => b.s - a.s).slice(0, 3)
    // (not before the third letter: it's long, and may be private)
    const clips = q.length < 3 ? [] : clip.items.filter(it => !it.picture && it.title.toLowerCase().includes(q)).slice(0, 3)

    const papers = q.length < 3 ? [] : files.find(q, 4, true)

    const found = good.length + faces.length + codes.length + clips.length + papers.length
    const rest = good.length >= 3 ? [] : hits.filter(x => x.s < 60 && (x.s > 20 || found === 0)).slice(0, 6 - good.length)
    for (const x of good.slice(0, 12).concat(rest)) out.push(x.it)
    if (faces.length > 0) out.push({ title: "Emoji", emojis: faces, glyph: "\u{f0785}", hue: "emoji", note: "emoji", verb: "copy", act: () => false })
    for (const x of codes) out.push({ title: x.it.title, glyph: "\u{f0169}", hue: "templates", note: "template", verb: "copy", act: x.it.act })
    for (const f of papers) out.push(files.row(f))
    for (const it of clips) out.push({ title: it.title, glyph: "\u{f0147}", hue: "clipboard", note: "clipboard", verb: "copy", act: it.act })
    if (timer && !sure) out.push(timer)
    out.push({
      title: "Search the web for “" + text + "”", glyph: "\u{f059f}", note: "web", verb: "search",
      act: () => { root.web(text); return false },
    })
    return out
  }
  function copied(text) {
    Quickshell.execDetached(["wl-copy", "--", text])
    Osd.show("\u{f0147}  " + text + " copied", -1)
  }
  // in your browser, and you with it: it opens a tab wherever its window is
  function web(text) {
    Quickshell.execDetached(["xdg-open", "https://www.google.com/search?q=" + encodeURIComponent(text)])
    toBrowser()
  }
  function toBrowser() {
    const w = wins.find(w => w.name === "brave-browser")
    if (w) jump(w)
  }

  // ── files and folders (scripts/files.sh) ──────────────────────────────────
  QtObject {
    id: files
    property var all: []                 // { path, name, low, names, dir, folder }, newest first
    property bool loading: false
    readonly property string script: Quickshell.shellPath("scripts/files.sh")

    function reload() { loading = all.length === 0; list.running = true }

    // Every word has to be somewhere in the path, one of them in the name
    // ("cp dsu" finds dsu.cpp in cp/); `named`: all of them in the name.
    // The name itself first, then what starts with it, a word that does, the
    // rest; the newest of equals.
    function find(text, most, named) {
      const words = text.toLowerCase().split(/[\s\/]+/).filter(w => w)
      if (words.length === 0) return all.filter(f => !f.folder).slice(0, most)
      const whole = text.trim().toLowerCase()
      const hits = []
      for (const f of all) {
        if (!words.every(w => (named ? f.name : f.low).includes(w)) || !words.some(w => f.name.includes(w))) continue
        const n = f.name
        const s = n === whole || n.replace(/\.[^.]+$/, "") === whole ? 0 : n.startsWith(whole) ? 1
                : n.split(/[\s\-_.()]+/).some(p => p.startsWith(words[0])) ? 2 : n.includes(whole) ? 3 : 4
        hits.push({ f, s, i: hits.length })
      }
      return hits.sort((a, b) => a.s - b.s || a.i - b.i).slice(0, most).map(x => x.f)
    }

    readonly property var kinds: [
      [/\.(png|jpe?g|webp|gif|bmp|svg|ico|heic|avif)$/, "\u{f021f}"], [/\.pdf$/, "\u{f0226}"],
      [/\.(mp4|mkv|webm|mov|avi)$/, "\u{f022b}"], [/\.(mp3|ogg|flac|wav|m4a|opus)$/, "\u{f0223}"],
      [/\.(zip|tar|gz|xz|zst|7z|rar)$/, "\u{f05c4}"],
      [/\.(c|cc|cpp|h|hpp|py|js|mjs|ts|tsx|jsx|mts|json|html|css|sh|lua|rs|go|java|sql|qml|toml|ya?ml)$/, "\u{f022e}"],
      [/\.(docx?|odt|rtf|txt|md)$/, "\u{f0219}"],
    ]
    function row(f) {
      return {
        title: f.path.split("/").pop(), note: f.dir, hue: "files",
        glyph: f.folder ? "\u{f024b}" : (files.kinds.find(k => k[0].test(f.name)) ?? [0, "\u{f0214}"])[1],
        verb: "open", freshly: "show in its folder",
        act: () => { files.run("open", f.path); return false },
        fresh: () => { files.run("show", f.path); return false },
      }
    }
    function run(what, path) {
      if (opener.running) return
      opener.command = [script, what, Quickshell.env("HOME") + "/" + path]
      opener.running = true
    }
    // in the browser: you go there with it
    property Process opener: Process {
      stdout: StdioCollector { onStreamFinished: if (text.trim() === "browser") root.toBrowser() }
      onExited: code => { if (code === 1) Osd.show("\u{f0214}  It isn't there any more", -1) }
    }

    property Process list: Process {
      command: [files.script, "list"]
      stdout: StdioCollector {
        onStreamFinished: {
          const out = []
          for (const line of text.split("\n")) {
            const a = line.indexOf("\t"), b = line.indexOf("\t", a + 1)
            if (b < 0) continue
            const path = line.slice(b + 1), cut = path.lastIndexOf("/")
            const low = path.toLowerCase()
            out.push({ path: path, low: low, name: low.slice(low.lastIndexOf("/") + 1),
                       dir: cut < 0 ? "~" : "~/" + path.slice(0, cut), folder: line.slice(a + 1, b) === "d" })
          }
          files.loading = false
          files.all = out
        }
      }
    }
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
    // the last 15 you used (a line of them), then all the others
    readonly property var recent: saved.recentEmoji.map(c => byChar[c]).filter(e => e).slice(0, 15)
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
      ["Search anything", "D", ["64 D"]],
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

    // Enter on one: do what the key does (press() in helpers.lua), once the
    // menu is gone. A row that stands for several keys does nothing.
    property string pressing: ""
    function press(description) {
      if (description === "") return true
      pressing = description
      root.close()
      return false
    }
    function pressed() {
      if (pressing === "") return
      Quickshell.execDetached(["hyprctl", "eval", "press([==[" + pressing + "]==])"])
      pressing = ""
    }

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
              const one = mine.length === 1 && !/mouse/.test(mine[0].key) ? mine[0].description : ""
              out.push({ title, keys: keys.split(" "), group: g.name, mods: g.mods, col: g.col, run: one !== "",
                         // the full descriptions and "super + shift h" find it too
                         search: [g.name, g.mods, keys].concat(mine.map(b => b.description),
                                 mine.map(b => binds.keysOf(b).join(" + "))).join(" "),
                         act: () => binds.press(one) })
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
