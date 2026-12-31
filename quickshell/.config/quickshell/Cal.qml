pragma Singleton
// Cal.qml — the state behind the calendar (CalendarPanel.qml): whether it's
// open, the day it's on, your events and their reminders. The date sums and
// the file format are in calendar.js.
//
// Events live in ~/.local/share/calendar/events.txt, one line each, fine to
// edit by hand (it's read again when it changes). Deleted ones go to
// trash.txt next to it.
//
// Reminders: a notification 10 minutes before an event, at 9:00 for an
// all-day one. What came up while the laptop was off or asleep is told once,
// together, when it's back.
//
// Open it from the clock, the menu, or `qs ipc call calendar toggle`.

import QtQuick
import Quickshell
import Quickshell.Io
import "calendar.js" as C

Singleton {
  id: root

  property bool open: false
  property bool yearView: false

  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property date now: clock.date
  readonly property string today: C.key(now)

  // ── the chosen day, "2026-12-24"; the month shown is always its month ─────
  property string day: C.key(new Date())
  property int wanted: 1                 // the 31st stays the 31st across shorter months
  readonly property int year: parseInt(day.slice(0, 4))
  readonly property int month: parseInt(day.slice(5, 7)) - 1

  function pick(k) { day = k; wanted = parseInt(k.slice(8)) }
  function move(n) { pick(C.addDays(day, n)) }
  function moveMonths(n) { day = C.addMonths(day, n, wanted) }
  function page(n) { moveMonths(yearView ? 12 * n : n) }
  function goToday() { pick(today) }
  function openMonth(m) { moveMonths(m - month); yearView = false }

  function toggle(asYear) {
    if (open) { open = false; return }
    yearView = asYear ?? false
    goToday()
    open = true
  }

  // on that day (from the menu)
  function show(k) { yearView = false; pick(k); open = true }

  // one panel at a time
  onOpenChanged: if (open) { Settings.open = false; Notifs.panelOpen = false; Sys.open = false; Menus.close() }
  readonly property bool others: Settings.open || Notifs.panelOpen || Menus.open || Share.open || Sys.open
  onOthersChanged: if (others) open = false

  // ── events: { line, date, time, repeat, except, text } ────────────────────
  readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/calendar"
  property var lines: []                 // the file, whatever is in it
  property bool ready: false             // read, or not there yet: safe to write
  readonly property var events: C.parse(lines)
  readonly property var dayEvents: C.on(events, day)
  function on(k) { return C.on(events, k) }

  FileView {
    id: file
    path: dirMaker.done ? root.dir + "/events.txt" : ""
    watchChanges: true
    blockWrites: true
    atomicWrites: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      const l = text().split("\n")
      if (l[l.length - 1] === "") l.pop()
      root.lines = l
      root.ready = true
    }
    onLoadFailed: err => {
      // only "there is none yet" may lead to a new file being written
      root.ready = err === FileViewError.FileNotFound
      if (root.ready) root.lines = []
    }
  }
  function save(l) {
    lines = l
    file.setText(l.length > 0 ? l.join("\n") + "\n" : "")
  }
  // the latest of it, right before a change: never write over an edit from outside
  function fresh() {
    if (!ready) return false
    file.reload()
    file.waitForJob()
    return ready
  }
  // the folder comes first: without it there's nothing to watch
  Process {
    id: dirMaker
    property bool done: false
    running: true
    command: ["mkdir", "-p", root.dir]
    onExited: done = true
  }

  // where an event is now (the file may have changed since it was drawn)
  function find(e) {
    const same = l => { const x = C.parseLine(l, 0); return x !== null && C.format(x) === C.format(e) }
    return e.line < lines.length && same(lines[e.line]) ? e.line : lines.findIndex(same)
  }

  // "15:00 dentist" on that day; false if there's nothing to add
  function add(k, input, repeat) {
    const i = C.parseInput(input)
    if (i.text === "" || !fresh()) return false
    const e = { date: k, time: i.time, repeat: repeat, except: [], text: i.text }
    save(lines.concat([C.format(e)]))
    noteLate(e)
    return true
  }
  // the same event (every time it comes) with a new time, text or repeat
  function change(old, input, repeat) {
    const i = C.parseInput(input)
    if (i.text === "" || !fresh()) return false
    const at = find(old)
    if (at < 0) return false
    const e = { date: old.date, time: i.time, repeat: repeat,
                except: repeat === old.repeat ? old.except : [], text: i.text }
    const l = lines.slice()
    l[at] = C.format(e)
    save(l)
    noteLate(e)
    return true
  }
  // all of it, or with `k` only that day of a repeating one
  function remove(e, k) {
    if (!fresh()) return
    const at = find(e)
    if (at < 0) return
    const l = lines.slice()
    if (k) l[at] = C.format(Object.assign({}, e, { except: e.except.concat([k]) }))
    else {
      Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" >> "$2"', "sh", l[at], dir + "/trash.txt"])
      l.splice(at, 1)
    }
    save(l)
  }

  // ── words ─────────────────────────────────────────────────────────────────
  function away(k) { return C.days(today, k) }
  // "Fri 8 Jan, 15:00"; with the year when it isn't this one
  function when(k, time) {
    return Qt.formatDate(C.date(k), k.slice(0, 4) === today.slice(0, 4) ? "ddd d MMM" : "ddd d MMM yyyy") + (time ? ", " + time : "")
  }
  // the clock's tooltip: the next event within a week
  readonly property string nextUp: {
    const n = C.next(events, now, 7)
    if (!n) return ""
    const start = C.startOf(n.e, n.day)
    return n.day === today ? n.e.time + " " + n.e.text + ", " + C.until(start - now)
         : (n.day === C.addDays(today, 1) ? "tomorrow" : Qt.formatDate(C.date(n.day), "dddd"))
           + (n.e.time ? " " + n.e.time : "") + " " + n.e.text
  }

  // ── reminders ─────────────────────────────────────────────────────────────
  // `last`: everything up to then has been told. Written down when something
  // was, and every ten minutes, so a restart neither repeats nor skips any.
  property real last: 0
  property var late: ({})                // added too late for its reminder: told as it starts
  function noteLate(e) {
    const k = [today, C.addDays(today, 1)].find(d => {
      const s = C.startOf(e, d).getTime()
      return e.time && C.occurs(e, d) && s > Date.now() && s - C.LEAD * C.MIN <= Date.now()
    })
    if (k) late = Object.assign({}, late, { [C.format(e)]: k })
  }

  FileView {
    id: stateFile
    path: Quickshell.statePath("calendar.json")
    blockLoading: true
    printErrors: false
    onAdapterUpdated: writeAdapter()
    JsonAdapter { id: told; property real until: 0 }
  }

  function check() {
    if (!ready) return
    const t = Date.now()
    if (last === 0) last = told.until > 0 && told.until <= t ? told.until : t
    if (last > t) last = t               // the clock was set back
    const all = C.due(events, last, t, late)
    last = t
    if (all.length > 0 || t - told.until >= 10 * C.MIN || told.until > t) told.until = t

    for (const x of all.filter(x => !x.missed))
      notify(x.e.text, x.e.time ? x.e.time + ", " + C.until(x.start - t) : "today")
    const missed = all.filter(x => x.missed)
    if (missed.length === 0) return
    const shown = missed.slice(-6).map(x =>
      Qt.formatDate(C.date(x.day), "ddd d MMM") + (x.e.time ? " " + x.e.time : "") + "  " + x.e.text)
    if (missed.length > 6) shown.unshift(missed.length - 6 + " earlier ones")
    notify(missed.length === 1 ? "Missed an event" : "Missed " + missed.length + " events", shown.join("\n"))
  }
  function notify(title, body) {
    const plain = body.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    Quickshell.execDetached(["notify-send", "-a", "Calendar", "-i", "calendar", "-t", "15000", "--", title, plain])
  }
  onNowChanged: if (!settling.running) check()
  // just started: the notification server needs a moment first
  Timer { id: settling; running: true; interval: 4000; onTriggered: root.check() }
}
