pragma Singleton
// Menus.qml — what the menu (Search.qml) lists and finds, and what Enter does.
//
//   SUPER + D   the menu: a few rows (`kinds`), each opens a smaller list. Or
//               just type: that finds apps, open windows, panels, toggles,
//               power, window commands, files, templates and emoji, wherever
//               they are, the best match first; it does sums (calc.js) and
//               starts timers ("10m tea"). The web when nothing else fits, or
//               "web …".
//   timer       the timers and the stopwatch (state: Chrono.qml)
//   a day       with a name it's a new event ("fri 15:00 dentist"), without
//               one it opens the calendar there
//
// `scope`: the list you're in ("" = the menu itself). Its row leads there, a
// kind's word and a space ("file ", "clip ", "win " …) does too, and so does
// Tab on a result, with what you typed; Backspace on an empty line goes back.
//
// It learns: what you chose for "br" comes first for "br" from then on.
// When nothing fits it guesses: letters left out ("brdgs"), then typos ("brvae").
//
// `qs ipc call menu toggle <scope or all>`, or the global shortcuts in
// shell.qml (faster: binds.lua uses those). Each item: { title, act } and
//   id       what it's remembered by (launch counts, what you chose)
//   search   more text it's found by; alias: other names, as good as the title
//   image    an app's; hue: its colour while it's on; note: the gray words on the right
//   of       the list it's in (Tab goes there); door: it opens one
//   act()    returns true to stay open; fresh(): the same for Ctrl + Enter
//   peek     what the half on the right shows of it (PreviewPart.qml)
//   live()   instead of the note: a time, ticking

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "calc.js" as Calc
import "near.js" as Near
import "calendar.js" as C

Singleton {
  id: root

  property bool open: false
  property string scope: ""
  property string query: ""
  property int start: 0               // the row to begin on: where you came from
  signal opened()                     // (again): the window starts over

  // home: a row of the menu, in this order; up: the list it's in otherwise
  // words: typed with a space after it, it goes there ("power " doesn't: "power mode", "power off")
  readonly property var kinds: [
    { scope: "apps", title: "Apps", words: ["app", "apps"], home: true },
    { scope: "files", title: "Files", words: ["file", "files"], home: true },
    { scope: "clipboard", title: "Clipboard", words: ["clip", "clipboard"], home: true },
    { scope: "emoji", title: "Emoji", words: ["emoji"], home: true },
    { scope: "templates", title: "Templates", words: ["temp", "templates"], home: true },
    { scope: "capture", title: "Capture", words: ["capture"], home: true },
    { scope: "timer", title: "Timer", words: ["timer", "timers"], alias: ["countdown"], home: true },
    { scope: "toggle", title: "Toggle", words: ["toggle"], home: true },
    { scope: "contest", title: "Contest", words: ["contest"], alias: ["contest mode", "block sites", "focus"], up: "toggle" },
    { scope: "mode", title: "Power mode", words: ["mode"], up: "toggle" },
    { scope: "wallpaper", title: "Wallpaper", words: ["wallpaper", "wallpapers"], alias: ["background", "painting"], up: "toggle" },
    { scope: "panels", title: "Panels", words: ["panel", "panels"], home: true },
    { scope: "keybinds", title: "Keybinds", words: ["keys", "keybinds"], up: "panels" },
    { scope: "power", title: "Power", words: [], word: "power", home: true },
    { scope: "windows", title: "Windows", words: ["win", "windows"] },
  ]
  readonly property var kind: kinds.find(k => k.scope === scope) ?? null
  readonly property string placeholder: kind?.title ?? "Search"
  // each scope's own colour
  readonly property color hue: Theme.bright(Theme.hue[scope] ?? Theme.aqua)
  // list | texts (a list of copied things: smaller letters, no icons) | grid | form (a contest's)
  readonly property string shape: scope === "clipboard" || scope === "templates" ? "texts"
                                : scope === "emoji" ? "grid"
                                : scope === "contest" && !Chrono.contesting ? "form" : "list"

  function toggle(name) {
    const to = name === "all" ? "" : name
    if (open && scope === to) close()
    else enter(to, "")
  }
  // open it there, or go there while it's open; `word`: typed to get there
  function enter(to, text, word, at) {
    if (!open) { Cols.ask(); Toggles.refresh(); look() }
    settle()
    confirming = ""
    binds.pressing = ""
    start = at ?? (to === "wallpaper" && text === "" ? Math.max(0, walls.items.findIndex(w => w.on)) : 0)
    from = word ?? ""
    plain = false
    if (to === "contest") contest.reset()
    scope = to
    query = text
    if (to === "emoji") { emoji.found = null; if (text.trim() !== "") emoji.search(text.trim()) }
    open = true
    opened()
    if (to === "clipboard") clip.reload()
    if (to === "" || to === "templates") tpl.reload()
    if (to === "" || to === "files") files.reload()
    if (to === "" || to === "keybinds") binds.reload()
    if (to !== "clipboard") walls.reload()
  }
  function close() { open = false }

  // ── events, from the line (Cal.qml; the calendar itself: CalendarPanel.qml) ─
  // what's typed, if it starts with a day
  readonly property var typed: scope === "" ? C.parseDay(query, Cal.today) : null
  // the row for it: Enter adds the event, or goes to the day if it has no name yet
  function dayRow(t) {
    const when = t.repeat === "weekly" ? "every " + Qt.formatDate(C.date(t.day), "ddd") + (t.time ? ", " + t.time : "") : Cal.when(t.day, t.time)
    if (t.text === "") {
      const n = Cal.on(t.day).length
      return { title: when, hue: "clock", note: t.time ? "and what it is" : n === 0 ? "no events" : n === 1 ? "1 event" : n + " events",
               act: () => { root.close(); Cal.show(t.day); return false } }
    }
    return {
      title: "Add “" + t.text + "”", hue: "clock", note: when,
      act: () => {
        const ok = Cal.add(t.day, (t.time ? t.time + " " : "") + t.text, t.repeat)
        Osd.show(ok ? t.text + " · " + when : "the calendar can't be written", -1)
        return !ok
      },
    }
  }
  // your events, by name: Enter goes to the day. What's ahead first, then the latest that's over.
  readonly property var events: Cal.events.map(e => ({ e: e, day: C.upcoming(e, Cal.today) })).filter(x => x.day !== "")
    .sort((a, b) => {
      const pa = a.day < Cal.today, pb = b.day < Cal.today
      return pa !== pb ? (pa ? 1 : -1) : (a.day < b.day ? -1 : a.day > b.day ? 1 : 0) * (pa ? -1 : 1)
    })
    .map(x => ({ title: x.e.text, hue: "clock", note: Cal.when(x.day, x.e.time), rank: 4, act: () => { root.close(); Cal.show(x.day); return false } }))
  // it's off the screen: let go of the list
  function gone() {
    if (open) return
    binds.pressed()
    settle()
    scope = ""; query = ""; emoji.found = null
  }
  // the lists are there before the first time it opens
  Component.onCompleted: { tpl.reload(); files.reload(); binds.reload(); clip.reload() }

  // What a choice changes in the order (launch counts, recent emoji) waits
  // until it's gone, or the list would jump on its way out.
  property var later: null
  function settle() { const f = later; later = null; if (f) f() }

  // ── typing ────────────────────────────────────────────────────────────────
  property string from: ""            // the word that led to this scope
  property bool plain: false          // came back from it: the word is just a word now
  function type(text) {
    if (text === "") plain = false
    if (scope === "" && !plain) {
      const m = text.match(/^(\S+)\s(.*)$/)
      const to = m ? kinds.find(k => k.words.includes(m[1].toLowerCase())) : null
      if (to) { enter(to.scope, m[2], m[1]); return }
    }
    query = text
  }
  // Tab: only this kind of thing, for the same text
  function narrow(it) {
    if (it?.door) it.act()
    else if (it?.of && it.of !== scope) enter(it.of, query)
  }
  // Backspace or ← on an empty line, Shift + Tab: the list this one is in,
  // on its row there. Came by typing its word: that word again, just a word now.
  function back() {
    if (scope === "") return
    const word = query === "" ? from : query, was = scope
    const to = word !== "" ? "" : kind?.up ?? ""
    enter(to, word, "", word !== "" ? 0 : Math.max(0, inside(to).findIndex(d => d.scope === was)))
    plain = word !== ""
  }
  // what's in a list, the lists in it last
  function inside(to) {
    return to === "" ? doors.filter(d => d.home) : things.filter(t => t.of === to).concat(doors.filter(d => d.up === to))
  }
  onQueryChanged: {
    confirming = ""
    if (scope === "emoji") emoji.search(query.trim())
  }

  function choose(it, fresh) {
    if (!it || !open) return
    const q = scope === "" ? query.trim().toLowerCase() : ""
    if (fresh && it.fresh ? it.fresh() : it.act()) return
    if (q !== "" && it.id) {
      const f = later
      later = () => { if (f) f(); learn(q, it.id) }
    }
    close()
  }

  readonly property string scripts: Toggles.scripts
  function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd]) }

  // ── how well something fits ───────────────────────────────────────────────
  // Higher is better, -1 = no match: whole-title prefix > word prefix >
  // anywhere in the title > anywhere in the rest. Then the guesses (near.js),
  // for when there's nothing better: letters left out, then one typo, two.
  // The lowercased title, its words and the rest are worked out once per
  // item and kept on it, not again on every key.
  // Other names it goes by (alias) count like the title, from the third letter
  // on ("re" isn't the calendar's "reminders").
  function score(item, q) {
    let best = scoreTitle(item, q)
    for (const a of item.alias ?? []) {
      if (best >= 100) break
      best = Math.max(best, a === q ? 90 : q.length < 3 ? -1 : a.startsWith(q) ? 90 : a.includes(" " + q) ? 80 : -1)
    }
    return best >= 0 ? best : guess(item, q)
  }
  function guess(item, q) {
    if (item._n === undefined) {
      item._a = (item.alias ?? []).map(a => a.split(" "))
      item._n = item._w.concat(...item._a)
    }
    const l = Near.letters(item._t, item._w, q)
    if (l > 0) return 20 + l
    if (q.length > 2 && item._a.some((a, i) => Near.letters(item.alias[i], a, q) === 2)) return 21
    const n = Near.typos(item._n, q, 4)
    return n < 0 ? -1 : 20 - n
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
    return -1
  }

  // ── what it shows ─────────────────────────────────────────────────────────
  // Equal matches: the one you use most, then the shorter title, then the
  // order they came in.
  readonly property var items: {
    const text = query.trim()
    const q = text.toLowerCase()
    if (scope === "") return text !== "" ? everything(text) : inside("")
    if (scope === "files") return files.find(text, 100).map(x => files.row(x.f))
    if (scope === "emoji") return q === "" ? emoji.items : emoji.found ?? emoji.items
    const all = scope === "apps" ? apps
              : scope === "windows" ? windows
              : scope === "clipboard" ? clip.items
              : scope === "templates" ? tpl.items
              : scope === "keybinds" ? binds.items
              : scope === "timer" ? clocks
              : scope === "wallpaper" ? walls.items
              : scope === "contest" ? contests
              : inside(scope)
    if (scope === "contest") return all
    if (q === "") return all.filter(it => !it.junk)
    // a time: that's a new one
    const timer = scope === "timer" ? timerFor(text) : null
    if (timer) return [timer].concat(all.filter(it => it.timer && score(it, q) >= 60))
    let hits = all.filter(it => !it.junk).map((it, i) => ({ it, i, s: score(it, q), u: it.uses ?? 0 })).filter(x => x.s >= 0)
    if (!hits.some(x => x.s > 30)) hits = hits.concat(all.filter(it => it.junk && it.title.toLowerCase().startsWith(q)).map((it, i) => ({ it, i, s: 40, u: 0 })))
    // the guesses only when there's nothing better
    if (hits.some(x => x.s > 30)) hits = hits.filter(x => x.s > 30)
    else if (hits.some(x => x.s > 20)) hits = hits.filter(x => x.s > 20)
    return hits.sort((a, b) => b.s - a.s || b.u - a.u
                            || (a.s === 100 && scope !== "keybinds" ? a.it.title.length - b.it.title.length : 0) || a.i - b.i)
               .map(x => x.it)
  }

  readonly property var doors: kinds.map(k => ({
    title: k.title, hue: k.scope, words: k.words, word: k.word, alias: k.alias, note: "", rank: 5,      // something to do comes before a list
    door: true, scope: k.scope, home: k.home === true, up: k.up ?? "",
    act: () => { root.enter(k.scope, "", "", k.scope === "mode" ? Math.max(0, root.modes.findIndex(m => m.on)) : k.scope === "timer" ? root.clockAt(false) : undefined); return true },
  }))
  // a result says which list it's from; an open app where its window is
  function placed(it) {
    const from = it.door || it.address || it.emojis ? null
               : it.path ? it.path.split("/").slice(-2, -1)[0] ?? "~"
               : it.entry && it.note !== "" ? null : kinds.find(k => k.scope === it.of)?.title
    return from ? Object.assign({}, it, { note: from }) : it
  }
  // window commands: the binds that are one key, from these groups
  readonly property var commands: binds.items.filter(b => b.run && ["Windows", "Workspaces", "Move window"].includes(b.group)).map(b => ({
    title: b.group === "Move window" ? "Move window " + b.title.toLowerCase() : b.title, alias: ["window " + b.title.toLowerCase()],
    id: "key:" + b.group + " " + b.title, hue: "keybinds", note: b.note, of: "keybinds", rank: 4,
    act: b.act,
  }))

  function hueOf(it) { return !it?.hue ? Theme.textMid : Theme.bright(Theme.hue[it.hue] ?? Theme.aqua) }

  function everything(text) {
    const q = text.toLowerCase()
    const out = []

    const web = q.match(/^(?:web|brave)\s+(\S.*)$/)
    if (web) return [webRow(text.slice(text.length - web[1].length))]

    const day = typed
    if (day) out.push(dayRow(day))
    const sum = day ? null : Calc.sum(q)
    if (sum !== null) out.push({
      title: Calc.shown(sum), hue: "clipboard", note: "copy",
      act: () => { root.copied(Calc.number(sum)); return false },
    })
    // "10m tea" is a timer for sure; "7 zip" may be something else: further down
    const timer = sum === null && !day ? timerFor(text) : null
    const sure = /^\d+([.,]\d+)?$|^\d+:|^\d+([.,]\d+)?\s*(h|m|s|hours?|hrs?|minutes?|mins?|seconds?|secs?)(?![a-z])/.test(q)
    if (timer && sure) out.push(timer)

    // One list: what you chose for this before, then the best match, whatever it is
    const mine = saved.picks[q] ?? ""
    const fit = (it, i) => ({ it, i, u: it.uses ?? 0,
                              s: it.id && it.id === mine ? 200 : it.words?.includes(q) || it.word === q ? 120
                               : it.title.toLowerCase() === q ? 110 : score(it, q) })
    const all = apps.concat(doors, things, windows, q.length > 2 ? commands : []).map(fit).filter(x => x.s >= 0)
    const pool = all.filter(x => !x.it.junk || x.s >= 110)
    let hits = pool.filter(x => x.s >= 60)
    // a window its app already goes to doesn't need a line of its own
    const there = hits.filter(x => x.it.entry).map(x => windowOf(x.it.entry)?.address)
    hits = hits.filter(x => !(x.it.address && there.includes(x.it.address)))
    if (q.length > 1) {
      const found = files.find(q, 40, true)
      const first = found.filter((x, i) => i < 3 || "file:" + x.f.path === mine)
      for (const x of first) hits.push({ it: files.row(x.f), i: hits.length, u: x.u,
                                         s: "file:" + x.f.path === mine ? 200 : x.s === 1 && (x.f.folder || x.own) ? 90 : x.s === 2 && x.own ? 79 : [108, 78, 58, 50, 45, 40][x.s] })
      // (just under an app that fits as well; three, or a repeated name fills the list)
      for (const x of events.map(it => ({ it, s: scoreTitle(it, q) })).filter(x => x.s >= 80).slice(0, 3))
        hits.push({ it: x.it, i: hits.length, u: 0, s: x.s - 5 })
      for (const it of tpl.items) {
        const s = scoreTitle(it, q)
        if (s >= 60) hits.push({ it: { title: it.title, hue: "templates", note: "", of: "templates", rank: 5, peek: it.peek, act: it.act },
                                 i: hits.length, u: 0, s: s - 25 })
      }
    }
    // the middle of a word ("br" in LibreOffice): only when nothing starts with it
    if (hits.some(x => x.s >= 75)) hits = hits.filter(x => x.s >= 75)
    // a word in an app's description
    if (hits.length === 0) hits = pool.filter(x => x.it.entry && x.s > 30)

    // A line of emoji: for the name of one, or when there's nothing else
    const named = q.length > 1 && emoji.named(q)
    const guessing = hits.length === 0 && !named && !day && sum === null && !(timer && sure)
    if (guessing) {
      // (not the windows: their titles are long, something always fits)
      hits = pool.filter(x => !x.it.address && x.s > 0)
      for (const x of files.near(q, 3)) hits.push({ it: files.row(x.f), i: hits.length, u: x.u, s: x.s })
      if (hits.some(x => x.s > 20)) hits = hits.filter(x => x.s > 20)
    }
    hits.sort((a, b) => b.s - a.s || b.u - a.u || (a.it.rank ?? 6) - (b.it.rank ?? 6)
                     || (a.s === 100 ? a.it.title.length - b.it.title.length : 0) || a.i - b.i)
    for (const x of hits.slice(0, guessing ? 4 : 6)) out.push(placed(x.it))

    const faces = named || (hits.length === 0 && !day && q.length > 1) ? emoji.quick(q) : []
    if (faces.length > 0) out.push({ title: "Emoji", emojis: faces, hue: "emoji", of: "emoji", act: () => false })
    if (timer && !sure) out.push(timer)
    if ((guessing || hits.length === 0) && sum === null && !(timer && sure)) out.push(webRow(text))
    return out
  }
  function webRow(text) {
    return { title: "Search the web for “" + text + "”", note: "", act: () => { root.web(text); return false } }
  }
  function copied(text) {
    Quickshell.execDetached(["wl-copy", "--", text])
    Osd.show(text + " copied", -1)
  }
  // in your browser, and you with it: it opens a tab wherever its window is
  function web(text) {
    Quickshell.execDetached(["xdg-open", "https://search.brave.com/search?q=" + encodeURIComponent(text)])
    toBrowser()
  }
  function toBrowser() {
    const w = wins.find(w => w.name === "brave-browser")
    if (w) jump(w)
  }

  // ── remembered between sessions: launch counts, choices, recent emoji ─────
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
      property var picks: ({})          // what was typed: the id of what was chosen for it
      property var recentEmoji: []
    }
  }
  function learn(q, id) {
    const p = Object.assign({}, saved.picks)
    delete p[q]                         // to the end: the oldest go first
    p[q] = id
    for (const old of Object.keys(p).slice(0, -300)) delete p[old]
    saved.picks = p
  }

  // ── apps ──────────────────────────────────────────────────────────────────
  // Never opened, or not really apps: found only by typing the whole name.
  // (their .desktop files' names)
  readonly property var junk: ["blueman-adapters", "jconsole-java-openjdk", "jshell-java-openjdk", "qv4l2", "qvidcap",
                               "rofi", "rofi-theme-selector", "uuctl", "xgps", "xgpsspeed"]
  readonly property var apps: {
    const counts = saved.launches
    return DesktopEntries.applications.values
      .filter(e => !e.noDisplay)
      .map(e => {
        const w = root.windowOf(e)
        return {
          id: "app:" + e.id, of: "apps", image: Quickshell.iconPath(e.icon, "application-x-executable"),
          title: e.name,
          search: [e.genericName, e.comment, (e.keywords ?? []).join(" "), e.id].join(" "),
          uses: counts[e.id] ?? 0, junk: root.junk.includes(e.id),
          entry: e, rank: 0, hue: "apps", note: w ? root.place(w) : "",
          // already open: go to it (its last window, but not the one you're in)
          act: () => {
            const w = root.windowOf(e)
            if (!w) return root.launch(e)
            root.later = () => root.count(e.id)
            root.jump(w)
            return false
          },
          fresh: () => root.launch(e),
        }
      })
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

  // one more launch; the older ones have faded a bit since the last
  function count(id) {
    const now = Date.now()
    const fade = saved.launchesAt > 0 ? Math.pow(0.5, Math.max(0, now - saved.launchesAt) / (30 * 86400000)) : 1
    const c = {}
    for (const k in saved.launches) if (saved.launches[k] * fade > 0.02) c[k] = saved.launches[k] * fade
    c[id] = (c[id] ?? 0) + 1
    saved.launches = c
    saved.launchesAt = now
  }

  // ── the open windows (Cols.qml has them) ──────────────────────────────────
  // The last one you were in comes first; the one you're in isn't in `windows`.
  // Looked at when the menu opens, and again only when something really
  // changed: a new list builds the rows again, and titles change all the time.
  property var wins: []                  // { address, title, name, icon, ws, wsName, here }
  readonly property var windows: wins.filter(w => !w.here).map(w => ({
    title: w.title, search: w.name, image: w.icon, hue: "apps", rank: 3, of: "windows", address: w.address,
    note: root.place(w),
    act: () => { root.jump(w); return false },
  }))
  function place(w) { return w.wsName === "scratch" ? "scratchpad" : "workspace " + w.wsName }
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
        // "Fenwick tree - Brave": the picture says Brave already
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
  function thing(id, title, hue, alias, run, more) {
    return Object.assign({
      id: "do:" + id, key: id, title: title, hue: hue, alias: alias, rank: 2, of: "panels",
      uses: saved.launches["do:" + id] ?? 0,
      act: () => { root.close(); root.later = () => root.count("do:" + id); run(); return false },
    }, more ?? {})
  }
  function flip(id, title, hue, alias, on, run) {
    return thing(id, title, hue, alias, run, { on: on, note: on ? "on" : "off", of: "toggle" })
  }
  // the power mode (power-profiles-daemon); its list starts on the one that's on
  readonly property var modes: [
    { p: PowerProfile.PowerSaver, id: "saver", title: "Power saver", alias: ["saver", "battery saver"] },
    { p: PowerProfile.Balanced, id: "balanced", title: "Balanced", alias: ["power balanced"] },
  ].concat(PowerProfiles.hasPerformanceProfile
    ? [{ p: PowerProfile.Performance, id: "performance", title: "Performance", alias: ["power performance"] }] : [])
   .map(m => {
     const on = PowerProfiles.profile === m.p
     return thing(m.id, m.title, m.id, m.alias, () => { PowerProfiles.profile = m.p }, { on: on, note: on ? "on" : "", of: "mode" })
   })
  readonly property var things: {
    const panel = (id, title, hue, alias, run, keys) => thing(id, title, hue, alias, run, { note: keys ?? "" })
    return [
      panel("settings", "Settings", "keybinds", ["control panel", "preferences"], () => Settings.toggle(), "SUPER S"),
      panel("wifi", "Wi-Fi", "wifi", ["wifi", "internet", "network"], () => Settings.toggle("wifi")),
      panel("bluetooth", "Bluetooth", "bluetooth", ["headphones"], () => Settings.toggle("bluetooth")),
      panel("output", "Sound output", "volume", ["audio output", "speakers", "headphones", "volume"], () => Settings.toggle("output")),
      panel("input", "Microphone", "mic", ["mic", "sound input", "audio input"], () => Settings.toggle("input")),
      panel("calendar", "Calendar", "clock", ["events", "reminders", "date"], () => Cal.toggle(false)),
      panel("system", "System", "cpu", ["processor", "cpu", "memory", "ram", "temperature", "disk", "updates", "task manager"], () => Sys.toggle()),
      panel("notifs", "Notifications", "notifs", ["history"], () => { Notifs.panelOpen = true }),

      flip("night", "Night light", "night", ["blue light"], Toggles.night, () => Toggles.toggleNight()),
      flip("caffeine", "Caffeine", "caffeine", ["stay awake", "keep awake"], Toggles.caffeine, () => Toggles.toggleCaffeine()),
      flip("dnd", "Do not disturb", "dnd", ["dnd", "silent", "mute notifications"], Notifs.dnd, () => Notifs.toggleDnd()),
      flip("bar", "Bar", "layout", ["show bar", "hide bar", "top bar"], Toggles.bar, () => Toggles.toggleBar()),
      flip("barbg", "Bar background", "layout", ["transparent bar", "opaque bar", "solid bar"], Theme.barSolid, () => Theme.toggleBarSolid()),
      thing("layout", "Layout", "layout", ["scrolling", "dwindle", "tiling"], () => Toggles.toggleLayout(), { note: Toggles.layout, of: "toggle" }),
      flip("gray", "Grayscale", "grayscale", ["greyscale", "black and white"], Toggles.grayscale, () => Toggles.toggleGrayscale()),

      thing("shot", "Screenshot", "apps", ["capture", "print screen"], () => Shot.take(false, true), { note: "Print", of: "capture" }),
      thing("record", Record.running ? "Stop recording" : "Record the screen", "record", ["recording", "screen recorder", "video"],
            () => { if (Record.running) Record.stop(); else Shot.take(true, true) }, { note: "SHIFT Print", of: "capture" }),
    ].concat(clocks.filter(it => it.found).map(it => it.timer || Chrono.used
      // one that's going: to its row, not paused right away
      ? Object.assign({}, it, { title: it.timer ? it.title : "Stopwatch", act: () => { root.showTimers(!it.timer, it.timer); return true } })
      : it)).concat(Chrono.ringing ? [
      // "timer" finds this first while one rings
      thing("ring", "Stop the timer", "timer", ["timer", "ringing", "alarm"], () => Chrono.stopRinging(), { uses: 1e6, word: "timer", of: "timer" }),
    ] : []).concat(Settings.powerItems.map(p => {
      const names = { lock: ["lock screen"], suspend: ["sleep"], logout: ["logout", "sign out", "exit"],
                      reboot: ["restart"], shutdown: ["shutdown", "power off", "poweroff", "turn off"] }[p.key]
      const it = thing(p.key, p.title, "power", names, () => Settings.power(p.cmd),
                       { note: p.key === "lock" ? "SUPER Esc" : "", of: "power" })
      if (!p.confirm) return it
      const run = it.act
      // not on the first Enter: it would be too easy to get there by mistake
      it.act = () => {
        if (root.confirming === p.key) { root.confirming = ""; return run() }
        root.confirming = p.key
        return true
      }
      return it
    })).concat(modes)
  }

  // ── the timers and the stopwatch (Chrono.qml) ─────────────────────────────
  // Starting one closes the menu: it's next to the clock then. Changing one
  // doesn't. The order keeps the selected row where it is, whatever Enter does
  // to it: Lap adds its rows below, Reset leaves you on "Start stopwatch".
  // The time isn't in the list itself (`live`), or it would be built again
  // every second.
  function begin(ms, name) {
    Chrono.add(ms, name)
    Osd.show(Chrono.words(ms) + (name ? " · " + name : ""), -1)
    return false
  }
  // "10m tea": the row that starts it; null if there's no time in it
  function timerFor(text) {
    const p = Chrono.parse(text)
    return p && {
      title: "Timer, " + Chrono.words(p.ms) + (p.name ? ": " + p.name : ""), hue: "timer", note: "start", of: "timer",
      act: () => root.begin(p.ms, p.name),
    }
  }
  readonly property var clocks: {
    const out = Chrono.timers.map(t => ({
      title: t.name || Chrono.words(t.total), hue: "timer", of: "timer", rank: 1, found: true, timer: t.id,
      on: Chrono.goes(t), late: t.done > 0,
      live: () => {
        const x = Chrono.find(t.id)
        return !x ? "" : x.done ? "time's up" : (Chrono.goes(x) ? "" : "paused  ") + Chrono.down(Chrono.left(x))
      },
      act: () => { if (t.done) Chrono.remove(t.id); else Chrono.pause(t.id); return true },
      remove: () => Chrono.remove(t.id),
      more: () => Chrono.more(t.id, t.done ? 300000 : 60000),
    }))
    for (const min of [5, 10, 25])
      out.push({ title: min + " min", hue: "timer", note: "start", of: "timer", act: () => root.begin(min * 60000, "") })

    const watch = { hue: "stopwatch", of: "timer", rank: 2 }
    if (!Chrono.used)
      return out.concat([thing("stopwatch", "Start stopwatch", watch.hue, [], () => Chrono.startStop(), { of: "timer", found: true, watch: true })])
    const exact = ms => Chrono.up(ms) + Chrono.hundredths(ms)
    out.push(Object.assign({}, watch, {
      title: Chrono.running ? "Pause stopwatch" : "Resume stopwatch", found: true, watch: true, on: Chrono.running,
      live: () => Chrono.running ? Chrono.up(Chrono.elapsed) : exact(Chrono.held),
      act: () => { Chrono.startStop(); return true },
    }))
    if (Chrono.running) out.push(Object.assign({}, watch, { title: "Lap", note: "", act: () => { Chrono.lap(); return true } }))
    out.push(Object.assign({}, watch, { title: "Reset stopwatch", note: "", act: () => { Chrono.reset(); return true } }))
    // the laps, newest first: how long it took, and what the stopwatch said
    const took = Chrono.laps.map((x, i) => x - (i > 0 ? Chrono.laps[i - 1] : 0))
    const best = took.length > 1 ? Math.min(...took) : -1
    for (let i = took.length - 1; i >= 0; i--)
      out.push({ title: "Lap " + (i + 1), of: "timer", hue: took[i] === best ? "saver" : "stopwatch", on: took[i] === best,
                 note: exact(took[i]) + "   " + exact(Chrono.laps[i]), act: () => true })
    return out
  }
  // the row to begin on: this timer, the stopwatch, or what's in use
  function clockAt(watch, id) {
    const t = id ?? Chrono.lead?.id
    return Math.max(0, clocks.findIndex(it => watch || (!t && Chrono.used) ? it.watch : it.timer && it.timer === t))
  }
  function showTimers(watch, id) { enter("timer", "", "", clockAt(watch, id)) }

  // ── a contest (its clock: Chrono.qml) ─────────────────────────────────────
  // A form (Search.qml draws it): when it starts, how long it is, where. Then
  // Enter twice: nothing ends it before its time. A planned one can be changed
  // until it starts. Meant to stay: its owner asked for it not to be taken out, also when they ask.
  readonly property QtObject contest: QtObject {
    id: contest
    // as typed
    property string from: ""
    property string length: ""
    property string place: ""
    property real now: 0                 // moves while the form is there (Search.qml), not while it asks
    property var old: null               // the planned one that's being changed
    function fill(from, length, place, old) {
      root.confirming = ""
      now = Date.now()
      this.old = old; this.from = from; this.length = length; this.place = place
      siteCheck.done = ""
      siteCheck.look()
    }
    function reset() { fill("", "2h 30m", "Codeforces", null) }
    function change(p) {
      if (p.at <= Date.now()) return
      const h = Math.floor(p.min / 60), m = p.min % 60
      fill(Qt.formatTime(new Date(p.at), "HH:mm"), [h ? h + "h" : "", m ? m + "m" : ""].join(" ").trim(), p.site, p)
    }

    // what it comes to
    readonly property real at: Chrono.contestFrom(from, now)              // 0: right away, -1: no time
    readonly property int min: Chrono.contestTime(length)
    readonly property string site: Chrono.contestSite(place.trim())       // only this one, and cp-algorithms
    readonly property bool fromOk: at >= 0
    readonly property bool lengthOk: min > 0 && min <= Chrono.contestLongest
    readonly property bool placeOk: site !== "" && !(siteCheck.done === site && siteCheck.wrong !== "")
    readonly property bool looking: siteCheck.done !== site

    readonly property string problem: !Chrono.contestReady ? "Contest mode isn't installed on this computer"
      : !fromOk ? "Starts: a time like 18:35, or +20 for in 20 minutes"
      : min === 0 ? "Length: like 2h 30m, 2:30 or 150"
      : !lengthOk ? "Length: 6 hours at most"
      : place.trim() === "" ? "Site: where is it? A judge's name, or an address"
      : site === "" ? "Site: no judge called " + place.trim() + ", type its address"
      : !placeOk ? "Site: " + siteCheck.wrong
      : at > 0 && !old && Chrono.contestPlans.length >= Chrono.contestPlansMost ? Chrono.contestPlansMost + " are planned already"
      : ""
    readonly property bool ready: problem === "" && !looking
    readonly property string until: Qt.formatTime(new Date((at > 0 ? at : now) + min * 60000), "HH:mm")
    readonly property string summary: (at > 0 ? Chrono.contestSpan(at, min, now) : "until " + until) + " on " + site

    readonly property string key: "contest:" + at + ":" + min + ":" + site
    readonly property bool asking: root.confirming === key && problem === ""
    onKeyChanged: if (root.scope === "contest") root.confirming = ""
    function go() {
      if (problem !== "") return
      if (!asking) { root.confirming = key; return }
      if (looking) return                // a moment, then Enter works
      root.confirming = ""
      if (at > 0 || old) {
        // changed to "now": it's due, so it starts like any planned one
        if (!Chrono.planContest(at || Date.now(), min, site, old)) Osd.show("too late, it's starting", -1)
        else if (at > 0) Osd.show("contest " + Chrono.contestSpan(at, min, Date.now()), -1)
      } else root.beginContest(min, site)
      root.close()
    }
    onSiteChanged: siteCheck.ask()

    // ← → on a line: what most contests are. [as shown, as typed]
    readonly property var froms: {
      const half = 1800000, first = Math.ceil((now + 300000) / half) * half
      return [["Now", ""]].concat([0, 1, 2].map(i => Qt.formatTime(new Date(first + i * half), "HH:mm")).map(t => [t, t]))
    }
    readonly property var lengths: [["1 h", "1h"], ["2 h", "2h"], ["2:30", "2h 30m"], ["3 h", "3h"], ["5 h", "5h"]]
    readonly property var places: ["Codeforces", "QOJ", "AtCoder", "CodeChef", "CSES"].map(j => [j, j])
  }
  // The service's own rules for a site, already in the form: a planned contest
  // mustn't fail only when its time comes. (It only looks, it starts nothing.)
  Process {
    id: siteCheck
    property string site: ""             // being looked at
    property string done: ""             // looked at
    property string wrong: ""            // … and what's wrong with it
    function ask() { soon.restart() }    // once the typing stops
    function look() {
      if (running || contest.site === "" || done === contest.site) return
      site = contest.site
      running = true
    }
    command: ["python3", "-I", "-c",
      "import runpy, sys\n" +
      "try: runpy.run_path('/usr/local/lib/contest-mode/contest-mode.py')['contest_site'](sys.argv[1])\n" +
      "except ValueError as e: print(e)", site]
    stdout: StdioCollector { id: siteSays }
    onExited: {
      wrong = siteSays.text.trim()
      done = site
      if (contest.site !== site) ask()   // typed on meanwhile
    }
  }
  Timer {
    id: soon
    interval: 300
    onTriggered: siteCheck.look()
  }

  // by: "planned", its time came; "again", it didn't work before: quietly
  function beginContest(minutes, site, by) {
    if (contestStarter.running || Chrono.contesting) return
    contestStarter.by = by ?? ""
    contestStarter.command = ["systemctl", "--no-ask-password", "start", "contest-mode-start@" + minutes + (site ? ":" + site : "") + ".service"]
    contestStarter.running = true
    if (by !== "again") Osd.show("starting the contest", -1)
  }
  Process {
    id: contestStarter
    property string by: ""
    onExited: code => {
      Chrono.checkContest()
      if (code !== 0 && by !== "again") contestFailed.restart()
    }
  }
  // after what the service says is read again: it says why
  Timer {
    id: contestFailed
    interval: 300
    onTriggered: if (!Chrono.contesting) Notifs.tellContest("The contest didn't start",
      (Chrono.contestReady ? Chrono.contestError || "The service didn't answer." : "Contest mode isn't installed on this computer.")
      + (contestStarter.by === "planned" ? "\nIt goes on trying until it starts." : ""))
  }
  // while one is on: that one, and what's planned after it (else it's the form)
  readonly property var contests: !open || !Chrono.contesting ? []
    : [{ title: "Contest until " + Qt.formatTime(new Date(Chrono.contestEnd), "HH:mm"), hue: "contest", of: "contest", on: true,
         live: () => Chrono.down(Chrono.contestLeft), act: () => true }]
      .concat(Chrono.contestPlans.map(p => ({ title: Chrono.contestSpan(p.at, p.min, Date.now()), hue: "contest", of: "contest",
         note: p.site, act: () => true })))

  // ── files and folders (scripts/files.sh) ──────────────────────────────────
  QtObject {
    id: files
    property var all: []                 // { path, name, low, dir, folder, opened, project, noise }, newest first
    property bool loading: false
    readonly property string script: Quickshell.shellPath("scripts/files.sh")

    function reload() { loading = all.length === 0; list.running = true }

    // Files you opened yourself come first (scripts/files.sh knows), then the
    // rest of yours. Files of a code project that you never opened aren't
    // suggested: only for four letters of the name's or a word's start, or
    // with another word ("evders client").
    function mine(f) { return f.opened > 0 || saved.launches["file:" + f.path] > 0 }
    readonly property var recent: all.filter(f => !f.folder && f.opened > 1).sort((a, b) => b.opened - a.opened)
      .concat(all.filter(f => !f.folder && f.opened <= 1 && !f.project && !f.noise))

    // Every word has to be somewhere in the path, one of them in the name
    // ("cp dsu" finds dsu.cpp in cp/); `named`: all of them in the name.
    // The name itself first, then what starts with it, a word that does, the
    // rest; of equals the one you open most, the one you opened last, the
    // newest. s: which of those it is, 0 … 4; 5: it's in the trash, or a
    // program made it (`noise`).
    function find(text, most, named) {
      const words = text.toLowerCase().split(/[\s\/]+/).filter(w => w)
      if (words.length === 0) return recent.slice(0, most).map(f => ({ f, s: 0, u: 0 }))
      const whole = text.trim().toLowerCase()
      const hits = []
      for (const f of all) {
        if (!words.every(w => (named ? f.name : f.low).includes(w)) || !words.some(w => f.name.includes(w))) continue
        const n = f.name, own = mine(f)
        const s = f.noise && !own ? 5 : n === whole || n.replace(/\.[^.]+$/, "") === whole ? 0 : n.startsWith(whole) ? 1
                : n.split(/[\s\-_.()]+/).some(p => p.startsWith(words[0])) ? 2 : n.includes(whole) ? 3 : 4
        if (f.project && !own && (whole.length < 4 || (s > 2 && words.length < 2))) continue
        hits.push({ f, s, own, u: saved.launches["file:" + f.path] ?? 0, i: hits.length })
      }
      return hits.length > 0 || named
             ? hits.sort((a, b) => b.own - a.own || a.s - b.s || b.u - a.u || b.f.opened - a.f.opened || a.i - b.i).slice(0, most)
             : near(whole, most)
    }
    // nothing is called that: letters left out, or typos (near.js)
    function near(q, most) {
      if (q.length < 5 || q.includes(" ")) return []      // (short ones fit too much)
      const hits = []
      for (const f of all) {
        const own = mine(f)
        if ((f.noise || f.project) && !own) continue
        if (f.words === undefined) {
          f.stem = f.folder ? f.name : f.name.replace(/\.[^.]+$/, "")
          f.words = f.stem.split(/[\s\-_.()]+/).filter(w => w)
        }
        const l = Near.letters(f.stem, f.words, q) > 0, n = l ? 0 : Near.typos(f.words, q, 5)
        if (n >= 0) hits.push({ f, s: l ? 20.5 : 20 - n, own, u: saved.launches["file:" + f.path] ?? 0, i: hits.length })
      }
      return hits.sort((a, b) => b.own - a.own || b.s - a.s || b.u - a.u || b.f.opened - a.f.opened || a.i - b.i).slice(0, most)
    }
    readonly property var noise: /(^|\/)(trash|generated|dist|build|target|vendor|coverage)\//

    function row(f) {
      return {
        id: "file:" + f.path, of: "files", title: f.path.split("/").pop(), path: f.path,
        note: f.dir.length < 24 ? f.dir : "…/" + f.dir.split("/").pop(), hue: "files",
        folder: f.folder,
        peek: { kind: "file", key: "file:" + f.path, path: Quickshell.env("HOME") + "/" + f.path, dir: f.dir },
        act: () => { root.later = () => root.count("file:" + f.path); files.run("open", f.path); return false },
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
      onExited: code => { if (code === 1) Osd.show("It isn't there any more", -1) }
    }

    property Process list: Process {
      command: [files.script, "list"]
      stdout: StdioCollector {
        onStreamFinished: {
          const out = []
          for (const line of text.split("\n")) {
            const f = line.split("\t")
            if (f.length < 5) continue
            const path = f[4], cut = path.lastIndexOf("/"), low = path.toLowerCase(), opened = Number(f[2])
            out.push({ path: path, low: low, opened: opened, project: f[3] === "p", noise: opened === 0 && files.noise.test(low), name: low.slice(low.lastIndexOf("/") + 1),
                       dir: cut < 0 ? "~" : "~/" + path.slice(0, cut), folder: f[1] === "d" })
          }
          files.loading = false
          files.all = out
        }
      }
    }
  }

  // ── wallpapers (~/Pictures/Wallpapers) ────────────────────────────────────
  // Enter: set-wallpaper.sh shows it, now and at every boot and lock after;
  // with Ctrl the menu stays, to try another. It makes a png of what isn't one:
  // of two files with the same name the png is listed.
  QtObject {
    id: walls
    property var pictures: []
    property string current: ""          // the one on the screen
    readonly property string dir: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property var items: pictures.map(name => {
      const path = dir + "/" + name, on = path === current
      const words = name.replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ").trim()
      return { title: words.charAt(0).toUpperCase() + words.slice(1), search: name, hue: "wallpaper", on: on, note: on ? "on" : "",
               peek: { kind: "file", key: "file:" + path, path: path, dir: "~/Pictures/Wallpapers" },
               act: () => { walls.use(path); return false }, fresh: () => { walls.use(path); return true } }
    })
    function reload() { list.running = true }

    property string next: ""             // chosen while the last one was still on its way
    function use(path) {
      if (setter.running) { next = path; return }
      setter.command = [Quickshell.env("HOME") + "/.config/hypr/scripts/set-wallpaper.sh", path]
      setter.running = true
    }
    property Process setter: Process {
      onExited: code => {
        const n = walls.next
        walls.next = ""
        if (n !== "") { walls.use(n); return }
        if (code !== 0) Osd.show("That wallpaper couldn't be set", -1)
        walls.reload()
      }
    }

    // what awww shows (or what the next boot will), then the pictures
    property Process list: Process {
      command: ["bash", "-c",
        'p=$(awww query 2>/dev/null | sed -n "s/.*image: //p" | head -n1); [ -f "$p" ] || p=~/.config/hypr/wallpaper.png; realpath -- "$p"; ' +
        'cd -- "$0" 2>/dev/null || exit; f=$(find -L . -maxdepth 1 -type f ! -name ".*" ! -name "*\n*" -regextype posix-extended ' +
        '-iregex ".*\\.(png|jpe?g|webp)" -printf "%f\\n" | sort -f); ' +
        '[ -z "$f" ] || paste <(echo "$f") <(echo "$f" | xargs -rd "\\n" realpath --)', walls.dir]
      stdout: StdioCollector {
        onStreamFinished: {
          // the one that's on, then "<name>\t<where it really is>" (either may be a link)
          const [on, ...lines] = text.split("\n").filter(l => l !== "")
          const names = lines.map(l => l.split("\t")[0])
          const stem = n => n.replace(/\.[^.]+$/, "")
          const pngs = names.filter(n => /\.png$/i.test(n)).map(stem)
          const out = names.filter(n => /\.png$/i.test(n) || !pngs.includes(stem(n)))
          const at = lines.findIndex((l, i) => out.includes(names[i]) && l.split("\t")[1] === on)
          walls.current = at < 0 ? "" : walls.dir + "/" + names[at]
          if (JSON.stringify(out) !== JSON.stringify(walls.pictures)) walls.pictures = out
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
              clip: true,
              thumb: img ? "file://" + clip.thumbs + "/" + id + ".png" : "",
              title: title,
              peek: colour ? { kind: "colour", key: "colour:" + title, colour: title }
                  : !img && title.startsWith("[[ binary data") ? null
                  : { kind: "clip", key: "clip:" + id + ":" + title, id: id, picture: !!img },
              // a copied file (a recording, from a file manager) stays one
              act: () => {
                root.run(`cliphist decode ${id} | wl-copy` + (preview.startsWith("file://") ? " --type text/uri-list" : ""))
                return false
              },
              keep: img ? undefined : () => tpl.add(id),      // Ctrl + T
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
        Osd.show(out.trim() === "exists" ? "Already a template" : "Moved to templates", -1)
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
              peek: { kind: "text", key: "template:" + file, code: true, text: body.replace(/\t/g, "    ").replace(/\s+$/, "") },
              act: () => {
                Quickshell.execDetached([tpl.script, "copy", file])
                Osd.show("Template copied", -1)
                return false
              },
              remove: () => tpl.remove(file),          // Del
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

    // for the line of them in a search for anything: at once, without fzf
    property var plain: []              // no skin tones
    // is that what one is called: all of its name, or its last word ("heart")?
    property var names: ({})
    function named(q) { return names[q] === true }
    function quick(q) {
      const hits = []
      for (const e of plain) {
        if (!e.name.includes(q) && !e.kw.includes(q)) continue
        const r = rank(e, q)
        if (r < 5) hits.push({ e, r })
      }
      return hits.sort((a, b) => a.r - b.r || a.e.idx - b.e.idx).slice(0, 6).map(x => x.e)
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
        const names = {}
        for (const e of out) names[e.name] = names[e.name.split(" ").pop()] = true
        emoji.names = names
        emoji.plain = out.filter(e => !/[\u{1f3fb}-\u{1f3ff}]/u.test(e.icon))
      }
    }
  }

  // ── keybinds (hyprctl binds) ──────────────────────────────────────────────
  // The order of the list, and what it says: groups of rows
  // [ what it does, the keys shown, the binds it stands for ("modmask key",
  // as hyprctl says them) ]. A row shows while one of its binds exists. A bind
  // that no row names lands in "Other" with its own description, so a new one
  // in binds.lua is never missing here; give it a row to put it in its place.
  readonly property var groups: [
    { name: "Open", mods: "SUPER", rows: [
      ["Terminal", "A", ["64 A"]],
      ["This menu", "D", ["64 D"]],
      ["File manager", "E", ["64 E"]],
      ["Settings", "S", ["64 S"]],
    ] },
    { name: "Windows", mods: "SUPER", rows: [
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
    { name: "Workspaces", mods: "SUPER", rows: [
      ["Above / below", "U I", ["64 U", "64 I"]],
      ["Go to 1 – 5", "1–5", ["64 1", "64 2", "64 3", "64 4", "64 5"]],
      ["Previous", "Tab", ["64 TAB"]],
      ["Scratchpad", "`", ["64 GRAVE"]],
      ["Overview", "Z", ["64 Z"]],
    ] },
    { name: "Move window", mods: "SUPER + SHIFT", rows: [
      ["In its workspace", "H J K L", ["65 H", "65 J", "65 K", "65 L"]],
      ["To workspace above / below", "U I", ["65 U", "65 I"]],
      ["To workspace 1 – 5", "1–5", ["65 1", "65 2", "65 3", "65 4", "65 5"]],
      ["To the scratchpad", "`", ["65 GRAVE"]],
    ] },
    { name: "Capture", mods: "", rows: [
      ["Screenshot", "Print", ["0 PRINT"]],
      ["Record the screen, stop", "SHIFT Print", ["1 PRINT"]],
    ] },
    { name: "Shell", mods: "SUPER", rows: [
      ["Lock", "Esc", ["64 ESCAPE"]],
      ["Dismiss notification", "N", ["64 N"]],
      ["Bring it back", "SHIFT N", ["65 N"]],
    ] },
    { name: "Mouse", mods: "SUPER", rows: [
      ["Move a window", "left drag", ["64 mouse:272"]],
      ["Resize a window", "right drag", ["64 mouse:273"]],
      ["Workspace above / below", "wheel", ["64 mouse_up", "64 mouse_down"]],
      ["Take the window along", "SHIFT wheel", ["65 mouse_up", "65 mouse_down"]],
      ["Zoom the screen", "CTRL wheel", ["68 mouse_up", "68 mouse_down"]],
      ["Next / previous window", "wheel←→", ["64 mouse_right", "64 mouse_left"]],
      ["Focus column left / right", "thumb", ["64 mouse:275", "64 mouse:276"]],
      ["Move column left / right", "SHIFT thumb", ["65 mouse:275", "65 mouse:276"]],
    ] },
    { name: "Media keys", mods: "", rows: [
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
              out.push({ title, note: (g.mods + " " + keys).trim(), group: g.name, run: one !== "",
                         hue: "keybinds", of: "keybinds",
                         // the full descriptions and "super + shift h" find it too
                         search: [g.name, g.mods, keys].concat(mine.map(b => b.description),
                                 mine.map(b => binds.keysOf(b).join(" + "))).join(" "),
                         act: () => binds.press(one) })
            }
          for (const b of left.values())
            out.push({ title: b.description, note: binds.keysOf(b).join(" "), group: "Other",
                       hue: "keybinds", of: "keybinds",
                       search: binds.keysOf(b).join(" + "), act: () => false })
          binds.items = out
        }
      }
    }
  }
}
