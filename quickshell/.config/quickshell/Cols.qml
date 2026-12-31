pragma Singleton
// Cols.qml — the columns of the workspace you're on, for the name in the bar
// (Columns.qml): which windows are stacked in each, what they're called, and
// where you are.
//
// The windows come from `hyprctl clients`, all in one answer (quickshell's own
// list changes one by one: half of them still at their old place). It's asked again
// when a window opens, closes, moves …; Hyprland says nothing when columns
// are swapped or stacked, so binds.lua sends an event of its own ("columns"),
// and there's a slow look now and then for what the mouse did.
// Which window has the focus comes from the events, at once.
//
// Names: the app's own ("brave"); for a terminal the program in it, from the
// window's title ("nvim"), or the terminal's name at a prompt. In tmux that
// needs `set-titles on` (.tmux.conf).

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
  id: root

  property var windows: []               // all of them, everywhere, as Hyprland lists them
  property var titles: ({})              // address → the title, newer than the one above
  property var seen: ({})                // address → when it last had the focus (a counter)
  property int count: 0
  property var mates: ({})               // address → who it was stacked with (see arrange)
  property var gone: ({})                // the addresses that closed: a late answer may still have them

  readonly property int workspace: Hyprland.focusedWorkspace?.id ?? 0

  // [{ key, wins: [{ address, name, title }], at }], left to right
  readonly property var columns: arrange(windows.filter(w => w.workspace.id === workspace))
  readonly property var byKey: { const m = {}; for (const c of columns) m[c.key] = c; return m }
  readonly property int current: {
    let best = -1, when = -Infinity
    columns.forEach((c, i) => {
      const t = last(c.wins[c.at])
      if (t > when) { when = t; best = i }
    })
    return best
  }
  function last(w) { return seen[w.address] ?? -1 - w.history }
  function when(w) { return seen[w.address] ?? -1 - w.focusHistoryID }

  // `every`: with all the floating windows (the overview)
  function arrange(all, every) {
    const list = all.filter(w => !w.floating)
    // a floating window counts only while you're in it: a column of its own, last
    const top = all.reduce((a, b) => !a || when(b) > when(a) ? b : a, null)
    const loose = every ? all.filter(w => w.floating) : top?.floating ? [top] : []
    // a fullscreen window isn't at its column's place: it goes by its mates'
    const x = w => {
      if (w.fullscreen > 0)
        for (const m of mates[w.address] ?? []) { const o = list.find(v => v.address === m && !(v.fullscreen > 0)); if (o) return o.at[0] }
      return w.at[0]
    }
    const cols = []
    for (const w of list.map(w => ({ w: w, x: x(w) })).sort((a, b) => a.x - b.x || a.w.at[1] - b.w.at[1])) {
      const c = cols[cols.length - 1]
      if (c && Math.abs(c.x - w.x) < 3) c.list.push(w.w)
      else cols.push({ x: w.x, list: [w.w] })
    }
    for (const w of loose) cols.push({ x: w.at[0], list: [w] })
    return cols.map(c => {
      const wins = c.list.map(w => ({ address: w.address, title: titles[w.address] ?? w.title,
                                      name: name(w.class, titles[w.address] ?? w.title), history: w.focusHistoryID }))
      let at = 0
      wins.forEach((w, i) => { if (last(w) > last(wins[at])) at = i })
      // the oldest window names the column: it stays itself while others come and go
      return { key: c.list.map(w => w.stableId).sort()[0], wins: wins, at: at }
    })
  }

  function step(dir) { lua('hl.dispatch(hl.dsp.focus({ direction = "' + dir + '" }))') }
  function lua(code) { Quickshell.execDetached(["hyprctl", "eval", code]) }

  // ── names ─────────────────────────────────────────────────────────────────
  readonly property var wrappers: ["sudo", "doas", "env", "exec", "command", "time", "nohup", "prime-run"]
  readonly property var shells: ["zsh", "bash", "fish", "sh", "tmux", "ghostty"]
  function name(cls, title) {
    const own = cls.split(".").pop().replace(/-browser$/, "")
    if (/ghostty|kitty|foot|alacritty|wezterm/i.test(cls)) return program(title) || own.toLowerCase()
    const n = Sys.entry(cls)?.name ?? ""
    return (n !== "" && n.length <= 14 ? n : own || title || "window").toLowerCase()
  }
  // the program a terminal's title is about; "" = the prompt, or can't tell
  function program(title) {
    title = title.trim()
    if (/^[✳✻✽⠀-⣿]/.test(title)) return "claude"
    if (/^[~\/…]/.test(title)) return ""               // the folder: it's at the prompt
    const l = title.split(/\s+/)
    while (l.length > 1 && (/^\w+=/.test(l[0]) || wrappers.includes(l[0]))) l.shift()
    const p = l[0].split("/").pop().replace(/:$/, "").toLowerCase()
    return /^[a-z0-9][\w.+-]*$/.test(p) && !shells.includes(p) ? p : ""
  }

  // ── asking Hyprland ───────────────────────────────────────────────────────
  property bool again: false
  function ask() { if (clients.running) again = true; else clients.running = true }
  Process {
    id: clients
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector { onStreamFinished: root.take(text) }
    onExited: if (root.again) { root.again = false; soon.restart() }
  }
  function take(text) {
    let l
    try { l = JSON.parse(text) } catch (e) { return }
    l = l.filter(w => w.mapped && !gone[w.address] && !(w.hidden && w.grouped.length > 0))
    const t = {}, s = {}, m = {}
    for (const w of l) {
      t[w.address] = titles[w.address] ?? w.title
      if (seen[w.address] !== undefined) s[w.address] = seen[w.address]
      m[w.address] = w.fullscreen > 0 ? mates[w.address] ?? []
        : l.filter(o => o !== w && !o.floating && !w.floating && o.workspace.id === w.workspace.id && Math.abs(o.at[0] - w.at[0]) < 3).map(o => o.address)
    }
    titles = t; seen = s; mates = m
    windows = l
  }

  Timer { id: soon; interval: 20; onTriggered: root.ask() }
  Timer { id: settled; interval: 300; onTriggered: root.ask() }      // once the layout is done with it
  Timer { interval: 10000; repeat: true; running: Toggles.bar; onTriggered: root.ask() }
  Component.onCompleted: ask()

  // a title waits a moment: a command that's over at once never shows
  property var fresh: ({})
  Timer {
    id: rename
    interval: 400
    onTriggered: { root.titles = Object.assign({}, root.titles, root.fresh); root.fresh = {} }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      const e = event.name, d = event.data
      if (e === "activewindowv2") {
        if (d !== "") root.seen = Object.assign({}, root.seen, { ["0x" + d.replace(/^0x/, "")]: ++root.count })
      } else if (e === "windowtitlev2") {
        const c = d.indexOf(",")
        root.fresh["0x" + d.slice(0, c).replace(/^0x/, "")] = d.slice(c + 1)
        if (!rename.running) rename.start()
      } else if (["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen",
                  "togglegroup", "configreloaded"].includes(e) || (e === "custom" && d === "columns")) {
        // a closed one leaves at once, the rest when the new list is here
        const a = "0x" + d.split(",")[0].replace(/^0x/, "")
        if (e === "openwindow") delete root.gone[a]
        if (e === "closewindow") { root.gone[a] = true; root.windows = root.windows.filter(w => w.address !== a) }
        soon.restart()
        settled.restart()
      }
    }
  }
}
