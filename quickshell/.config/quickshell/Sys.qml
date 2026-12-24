pragma Singleton
// Sys.qml — the state behind the system panel (SystemPanel.qml): whether it's
// open, what scripts/system.py measures, the last minute of it for the
// graphs, how apps are closed, and how many updates are waiting (scripts/updates.sh).
//
// Nothing is measured while nobody looks: the script runs only as long as the
// panel is open or the logo's tooltip shows (`peek`).
//
// Open it with SUPER + R, a click on the Arch logo, or
// `qs ipc call system toggle`.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property bool open: false
  property bool peek: false              // the logo's tooltip (Logo.qml)
  readonly property bool looking: open || peek
  onLookingChanged: if (looking) now = null      // not the numbers from last time
  onPeekChanged: if (peek && Date.now() - checked > 600000) checkUpdates()
  function toggle() { open = !open }

  // one panel at a time
  onOpenChanged: {
    if (!open) return
    Settings.open = false; Notifs.panelOpen = false; Cal.open = false; Menus.close()
    cpuPast = []; memPast = []; tempPast = []
    checkUpdates()
  }
  readonly property bool others: Settings.open || Notifs.panelOpen || Menus.open || Share.open || Cal.open
  onOthersChanged: if (others) open = false

  // ── the numbers, every two seconds ────────────────────────────────────────
  readonly property string script: Quickshell.shellPath("scripts/system.py")
  readonly property int samples: 30      // a minute
  property var now: null                 // the script's last line; null until the first
  property var byId: ({})                // the apps: { id, name, pids, cpu, mem, can }, `calm` = cpu smoothed
  property var cpuPast: []               // 0 … 1, newest last
  property var memPast: []
  property var tempPast: []

  Process {
    running: root.looking
    command: [root.script, "watch", "2"]
    stdout: SplitParser {
      onRead: line => {
        try { root.take(JSON.parse(line)) } catch (e) { console.warn("system.py:", e) }
      }
    }
  }
  function past(list, v) { return list.concat([Math.max(0, Math.min(1, v))]).slice(-samples) }
  function take(d) {
    const ids = {}
    for (const a of d.apps) {
      const was = byId[a.id]
      a.calm = was ? 0.6 * was.calm + 0.4 * a.cpu : a.cpu
      ids[a.id] = a
    }
    byId = ids
    now = d
    cpuPast = past(cpuPast, d.cpu / 100)
    memPast = past(memPast, d.mem.used / d.mem.total)
    if (d.temp !== null) tempPast = past(tempPast, (d.temp - 30) / 70)   // 30° … 100°
    // gone, or still there four seconds after it was asked to go?
    const c = {}
    for (const id in closing) if (ids[id]) c[id] = closing[id]
    closing = c
  }

  // ── closing an app: asked first (SIGTERM), then by force ──────────────────
  property var closing: ({})             // id → when it was asked
  function stubborn(id) { return closing[id] !== undefined && now !== null && Date.now() - closing[id] > 4000 }
  function close(id) {
    if (!byId[id]?.can) return
    closing = Object.assign({}, closing, { [id]: Date.now() })
    Quickshell.execDetached([script, "close", id])
  }
  function kill(id) {
    if (byId[id]?.can) Quickshell.execDetached([script, "kill"].concat(byId[id].pids))
  }

  // ── updates ───────────────────────────────────────────────────────────────
  property int updates: -1               // -1 = can't tell
  property int aur: 0                    // how many of them are from the AUR
  property real checked: 0               // when
  readonly property bool checking: check.running
  function checkUpdates() { if (!check.running) check.running = true }
  Process {
    id: check                            // (goes on if the panel closes: it's quick)
    command: [Quickshell.shellPath("scripts/updates.sh")]
    stdout: StdioCollector { id: counts }
    onExited: code => {
      root.checked = Date.now()
      const f = counts.text.trim().split(" ").map(Number)
      const ok = code === 0 && f.length === 2
      root.updates = ok ? f[0] + f[1] : -1
      root.aur = ok ? f[1] : 0
    }
  }
  // paru asks before it does anything; the window stays to be read
  function update() {
    open = false
    Quickshell.execDetached(["ghostty", "--class=rice.floating", "-e", "sh", "-c",
      'if command -v paru >/dev/null; then paru; else sudo pacman -Syu; fi; printf "\\nEnter closes this window "; read -r _'])
  }

  // a program's name → its launcher entry (name, icon), by the program that
  // entry starts or by its id: brave → brave-browser.desktop, "Brave"
  readonly property var entries: {
    const m = {}
    const add = (k, e) => { k = (k ?? "").toLowerCase(); if (k !== "" && !m[k]) m[k] = e }
    const all = DesktopEntries.applications.values.filter(e => !e.noDisplay)
    for (const e of all) add(e.id, e)
    for (const e of all) add(e.id.split(".").pop(), e)
    for (const e of all) if (!e.runInTerminal) add((e.command[0] ?? "").split("/").pop(), e)
    return m
  }
  function entry(name) { return entries[name.toLowerCase()] ?? null }

  // ── words ─────────────────────────────────────────────────────────────────
  function size(b) {
    const mb = b / 1048576
    return mb < 1000 ? Math.round(mb) + " MB" : (mb / 1024).toFixed(mb < 10240 ? 1 : 0) + " GB"
  }
  function duration(s) {
    const d = Math.floor(s / 86400), h = Math.floor(s / 3600) % 24, m = Math.floor(s / 60) % 60
    return d > 0 ? d + " d " + h + " h" : h > 0 ? h + " h " + m + " min" : m + " min"
  }
}
