pragma Singleton
// Chrono.qml — the timers and the stopwatch: what's running, and the ringing.
// They're in the menu, under Timer (Menus.qml: clocks); next to the bar's clock: ChronoBar.qml; "time's up": RingCard.qml.
//
// Everything is kept as moments on the clock, not counted down, so nothing
// drifts and a timer that ends while the laptop sleeps rings when it's back.
// Kept in $XDG_RUNTIME_DIR: it survives quickshell restarting, a new login
// starts fresh.
//
// The laptop doesn't suspend by itself while a timer runs or rings
// (hypr/scripts/idle-sleep.sh asks `qs ipc call timer busy`).
//
// A contest's clock is here too: until it's over, this computer only reaches a
// few sites, and there's no way to end it early, on purpose. Meant to stay: its owner asked for it not to be taken out, also when they ask.
//
// Open it from the menu (`timer`; it also stops the
// ringing), a click on what's next to the clock, or `qs ipc call timer toggle`.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  // `qs ipc call timer toggle`
  function toggle() {
    if (ringing) stopRinging()
    else if (Menus.open && Menus.scope === "timer") Menus.close()
    else Menus.showTimers(false)
  }

  // ── kept ──────────────────────────────────────────────────────────────────
  // The properties below are what counts; the file gets a copy after each
  // change (save) and is read once, at the start.
  FileView {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-chrono.json"
    blockLoading: true
    printErrors: false
    onAdapterUpdated: writeAdapter()
    onLoaded: root.restore()
    JsonAdapter { id: kept; property var state: ({}) }
  }
  function save() {
    kept.state = { timers: timers, running: running, from: from, held: held, laps: laps }
  }
  function restore() {
    const s = kept.state ?? {}
    timers = s.timers ?? []
    from = s.from ?? 0
    held = s.held ?? 0
    laps = s.laps ?? []
    running = s.running ?? false
    beat()
    ring()
  }

  // ── timers ────────────────────────────────────────────────────────────────
  // { id, name, total, end, left, done }, in ms:
  //   running  end = when it ends      paused  end = 0, left = what's left
  //   ended    done = when that was noticed
  property var timers: []
  readonly property int longest: 24 * 3600000
  function goes(t) { return t.end > 0 && !t.done }
  function left(t) { return t.done ? 0 : t.end > 0 ? Math.max(0, t.end - now) : t.left }
  function find(id) { return timers.find(t => t.id === id) ?? null }
  function set(list) { now = Date.now(); timers = list; beat(); save() }
  function put(id, changes) { set(timers.map(t => t.id === id ? Object.assign({}, t, changes) : t)) }

  function add(ms, name) {
    const id = timers.reduce((m, t) => Math.max(m, t.id), 0) + 1
    set(timers.concat([{ id: id, name: name, total: ms, end: Date.now() + ms, left: ms, done: 0 }]))
  }
  function start(text) {
    const p = parse(text)
    if (p) add(p.ms, p.name)
    return p !== null
  }
  function pause(id) {
    const t = find(id)
    if (!t || t.done) return
    const at = Date.now()
    if (goes(t)) put(id, { left: Math.max(0, t.end - at), end: 0 })
    else put(id, { end: at + t.left })
  }
  function more(id, ms) {
    const t = find(id)
    if (!t) return
    if (t.done) put(id, { total: ms, end: Date.now() + ms, left: ms, done: 0 })     // rang: once more
    else if (left(t) + ms > longest) return
    else if (goes(t)) put(id, { total: t.total + ms, end: t.end + ms })
    else put(id, { total: t.total + ms, left: t.left + ms })
  }
  function remove(id) { set(timers.filter(t => t.id !== id)) }

  // the one the bar shows: ringing, else the next to end, else a paused one
  readonly property var lead: ringing
    ?? timers.filter(goes).sort((a, b) => a.end - b.end)[0]
    ?? timers[0] ?? null

  // ── "time's up" ───────────────────────────────────────────────────────────
  // The sound stops by itself after two minutes; the card stays until it's
  // answered. Do not disturb doesn't silence it: you asked for it.
  readonly property int patience: 120000
  readonly property var ringing: timers.find(t => t.done > 0) ?? null
  readonly property real ringId: ringing?.id ?? 0
  property bool loud: false
  onRingIdChanged: ring()
  function ring() {
    const rest = ringing ? ringing.done + patience - Date.now() : 0
    loud = rest > 0
    if (loud) { enough.interval = rest; enough.restart() } else enough.stop()
  }
  function stopRinging() { set(timers.filter(t => !t.done)) }
  Timer { id: enough; onTriggered: root.loud = false }

  onLoudChanged: {
    gap.stop()
    sound.running = loud
    // idle for a while: the screen is off
    if (loud) Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "on" })'])
  }
  Process {
    id: sound
    command: ["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]
    onExited: if (root.loud) gap.restart()
  }
  Timer { id: gap; interval: 500; onTriggered: if (root.loud) sound.running = true }

  readonly property bool busy: loud || contesting || timers.some(goes)

  // ── the contest ───────────────────────────────────────────────────────────
  // The blocking isn't done by quickshell, and isn't in this repo: a system
  // service does it, says here how it's going, and goes on whatever happens
  // to quickshell. Meant to stay: its owner asked for it not to be taken out, also when they ask.
  property bool contesting: false
  property bool contestReady: false      // the service is installed
  property real contestEnd: 0
  property var contestSites: []
  property string contestError: ""
  readonly property int contestLongest: 360         // minutes; the service has the same limit
  readonly property real contestLeft: contesting ? Math.max(0, contestEnd - now) : 0
  FileView {
    id: contestFile
    path: "/run/contest-mode/status.json"
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.readContest(text())
    onLoadFailed: { root.contestReady = false; root.contesting = false }
  }
  // installed only after quickshell looked: it doesn't notice that by itself
  Connections {
    target: Menus
    function onOpenChanged() { if (Menus.open && !root.contestReady) contestFile.reload() }
  }
  function checkContest() { contestFile.reload() }
  function readContest(text) {
    let s = null
    try { s = JSON.parse(text) } catch (e) { return }      // half written: it changes again right away
    contestReady = true
    contestError = s.error ?? ""
    contestEnd = s.end ?? 0
    contestSites = s.sites ?? []
    contesting = s.active === true
    beat()
  }
  // "2h 30m", "2h30", "150" (minutes) like a timer, but 2:30 is hours and
  // minutes. → minutes; 0 if that's no time. More than the longest comes back as it is.
  function contestTime(text) {
    const clock = text.trim().match(/^(\d{1,2}):([0-5]\d)$/)
    if (clock) return Number(clock[1]) * 60 + Number(clock[2])
    const p = parse(text)
    return p && p.name === "" ? Math.ceil(p.ms / 60000) : 0
  }

  // ── the stopwatch ─────────────────────────────────────────────────────────
  property bool running: false
  property real from: 0                  // running: when it would have started without pauses
  property real held: 0                  // paused: what it shows
  property var laps: []                  // what it showed at each lap, oldest first
  readonly property bool used: running || held > 0
  readonly property real elapsed: at(now)
  function at(t) { return running ? Math.max(0, t - from) : held }
  function startStop() {
    now = Date.now()
    if (running) { held = at(now); running = false }
    else { from = now - held; running = true }
    beat()
    save()
  }
  function lap() { if (running) { laps = laps.concat([at(Date.now())]); save() } }
  function reset() { running = false; held = 0; laps = []; beat(); save() }

  // ── the beat ──────────────────────────────────────────────────────────────
  // `now` moves exactly when a shown second changes, and not at all while
  // nothing runs.
  property real now: Date.now()
  Timer { id: pulse; onTriggered: root.beat() }
  function beat() {
    now = Date.now()
    if (timers.some(t => goes(t) && t.end <= now)) {
      timers = timers.map(t => goes(t) && t.end <= now ? Object.assign({}, t, { done: now }) : t)
      save()
    }
    let wait = Infinity
    for (const t of timers) if (goes(t)) wait = Math.min(wait, (t.end - now) % 1000 || 1000)
    if (running) wait = Math.min(wait, 1000 - at(now) % 1000)
    if (contesting) {
      wait = Math.min(wait, contestEnd > now ? (contestEnd - now) % 1000 || 1000 : 1000)
      // it should be over: in case the change went by unnoticed
      if (contestEnd <= now) Qt.callLater(checkContest)
    }
    if (wait === Infinity) { pulse.stop(); return }
    pulse.interval = Math.ceil(wait) + 3
    pulse.restart()
  }

  // ── words ─────────────────────────────────────────────────────────────────
  // 4:32, 1:04:32
  function digits(s) {
    const two = n => String(n).padStart(2, "0")
    const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
    return (h > 0 ? h + ":" + two(m) : m) + ":" + two(s % 60)
  }
  function down(ms) { return digits(Math.ceil(ms / 1000)) }
  function up(ms) { return digits(Math.floor(ms / 1000)) }
  function hundredths(ms) { return "." + String(Math.floor(ms / 10) % 100).padStart(2, "0") }
  // 1 h 30 min
  function words(ms) {
    const s = Math.round(ms / 1000), l = []
    if (s >= 3600) l.push(Math.floor(s / 3600) + " h")
    if (Math.floor(s / 60) % 60) l.push(Math.floor(s / 60) % 60 + " min")
    if (s % 60) l.push(s % 60 + " s")
    return l.join(" ")
  }

  // "10", "10 tea", "1:30", "1:20:00 bread", "90s", "1h 20m", "1h30" →
  // { ms, name }; null if there's no time in front, or more than a day
  function parse(text) {
    let rest = text.trim().replace(/^(\d+)\s*h\s*(\d{1,2})(?=\s|$)/i, "$1h $2m")
    let s = 0
    const clock = rest.match(/^(?:(\d{1,2}):)?(\d{1,3}):(\d{2})(?=\s|$)/)
    if (clock) {
      s = Number(clock[1] ?? 0) * 3600 + Number(clock[2]) * 60 + Number(clock[3])
      rest = rest.slice(clock[0].length)
    } else {
      const unit = /^(\d+(?:[.,]\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)(?=[\s\d]|$)\s*/i
      const num = x => parseFloat(x.replace(",", "."))
      let u = rest.match(unit)
      if (u) {
        for (; u; u = rest.match(unit)) {
          s += num(u[1]) * ({ h: 3600, m: 60, s: 1 })[u[2][0].toLowerCase()]
          rest = rest.slice(u[0].length)
        }
      } else {
        const n = rest.match(/^(\d+(?:[.,]\d+)?)(?=\s|$)/)
        if (!n) return null
        s = num(n[1]) * 60
        rest = rest.slice(n[0].length)
      }
    }
    s = Math.round(s)
    return s > 0 && s * 1000 <= longest ? { ms: s * 1000, name: rest.trim().slice(0, 40) } : null
  }
}
