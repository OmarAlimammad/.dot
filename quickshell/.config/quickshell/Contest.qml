pragma Singleton
// Contest.qml — contest mode: until the time is up, this computer only reaches
// a few sites, and there are no admin rights to change that with. There's no
// way to end it early, on purpose.
//
// The blocking isn't done here, and isn't in this repo: a system service does it,
// and keeps going whatever happens to quickshell. This starts one (the menu:
// `contest 2h 30m`), shows what's left next to the clock (ContestBar.qml), and
// keeps do not disturb on meanwhile. The laptop doesn't suspend by itself
// during one (shell.qml: timer busy).

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property int longest: 360          // minutes; the service has the same limit

  // ── what the service says ─────────────────────────────────────────────────
  property bool installed: false
  property bool active: false
  property real end: 0
  property real total: 0
  property var sites: []
  property string error: ""

  FileView {
    id: file
    path: "/run/contest-mode/status.json"
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.read(text())
    onLoadFailed: { root.installed = false; root.active = false }
  }
  // installed only after quickshell looked: it doesn't notice that by itself
  Connections {
    target: Menus
    function onOpenChanged() { if (Menus.open && !root.installed) file.reload() }
  }
  function read(text) {
    let s = null
    try { s = JSON.parse(text) } catch (e) { return }      // half written: it changes again right away
    installed = true
    error = s.error ?? ""
    end = s.end ?? 0
    total = s.total ?? 0
    sites = s.sites ?? []
    now = Date.now()
    active = s.active === true
  }

  // ── starting ──────────────────────────────────────────────────────────────
  // "2h 30m", "2h30", "150" (minutes) like a timer, but 2:30 is hours and
  // minutes. → minutes; 0 if that's no time. More than `longest` comes back as it is.
  function parse(text) {
    const clock = text.trim().match(/^(\d{1,2}):([0-5]\d)$/)
    if (clock) return Number(clock[1]) * 60 + Number(clock[2])
    const p = Chrono.parse(text)
    return p && p.name === "" ? Math.ceil(p.ms / 60000) : 0
  }
  function endsAt(minutes) { return Qt.formatTime(new Date(Date.now() + minutes * 60000), "HH:mm") }

  function start(minutes) {
    if (starter.running || active) return
    starter.command = ["systemctl", "--no-ask-password", "start", "contest-mode-start@" + minutes + ".service"]
    starter.running = true
    Osd.show("\u{f0538}  starting the contest", -1)
  }
  Process {
    id: starter
    onExited: code => {
      file.reload()
      if (code !== 0) failed.restart()
    }
  }
  // after the file is read again: it says why
  Timer {
    id: failed
    interval: 300
    onTriggered: if (!root.active) root.tell("The contest didn't start",
      root.installed ? root.error || "The service didn't answer." : "Contest mode isn't installed on this computer.")
  }
  function tell(title, text) { Quickshell.execDetached(["notify-send", "-a", "Contest", "--", title, text]) }

  // ── meanwhile ─────────────────────────────────────────────────────────────
  onActiveChanged: {
    if (active) {
      if (!Notifs.dnd) { Toggles.keepContestDnd(true); Notifs.setDnd(true) }
      Osd.show("\u{f0538}  contest until " + Qt.formatTime(new Date(end), "HH:mm"), -1)
    } else {
      if (Toggles.contestDnd) { Toggles.keepContestDnd(false); Notifs.setDnd(false) }
      tell("The contest is over", "Everything is open again.")
    }
  }

  property real now: Date.now()
  readonly property real left: active ? Math.max(0, end - now) : 0
  readonly property string shown: Chrono.down(left)
  Timer {
    interval: 1000
    running: root.active
    repeat: true
    onTriggered: {
      root.now = Date.now()
      // it should be over: in case the change went by unnoticed
      if (root.left === 0) file.reload()
    }
  }
}
