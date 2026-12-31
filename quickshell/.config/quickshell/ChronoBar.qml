// ChronoBar.qml — next to the bar's clock while it's in use: the stopwatch on
// the left, the next timer to end on the right
// ("+1" = there are more). Fainter while paused, red when the time is up.
// Click = its row in the menu, right-click = pause / go on.
// `contest`: what's left of a contest, or, fainter, when the next planned one
// starts (click: the form in the menu). Takes no room otherwise. Once it's on
// there's nothing to click: it ends when it ends.

import QtQuick

Item {
  id: root

  property bool stopwatch: false
  property bool contest: false
  readonly property var t: Chrono.lead
  readonly property var plan: contest && !Chrono.contesting ? Chrono.contestPlans[0] ?? null : null
  readonly property bool still: contest ? plan !== null : stopwatch ? !Chrono.running : t !== null && !t.done && !Chrono.goes(t)

  Reveal { id: reveal; open: root.contest ? Chrono.contesting || root.plan !== null : root.stopwatch ? Chrono.used : root.t !== null }
  visible: reveal.alive
  opacity: reveal.progress
  transform: Translate { x: (root.stopwatch ? 1 : -1) * Theme.rise * (1 - reveal.progress) }
  implicitWidth: contest && !reveal.alive ? 0 : module.implicitWidth
  implicitHeight: module.implicitHeight

  Module {
    id: module
    text: root.plan ? "\u{f0538} " + Qt.formatTime(new Date(root.plan.at), "HH:mm")
        : root.contest ? Chrono.down(Chrono.contestLeft)
        : root.stopwatch ? Chrono.up(Chrono.elapsed)
        : !root.t ? "0:00"
        : Chrono.down(Chrono.left(root.t)) + (Chrono.timers.length > 1 ? " +" + (Chrono.timers.length - 1) : "")
    // paused: still its own colour, to tell which one it is
    readonly property color hue: root.contest ? Theme.hue.contest : root.stopwatch ? Theme.hue.stopwatch : Theme.hue.timer
    color: root.still ? Theme.alpha(hue, 0.7) : root.t?.done && !root.stopwatch && !root.contest ? Theme.crit : Theme.bright(hue)
    hoverColor: root.still ? Theme.bright(hue) : Theme.textBody

    tipIcon: root.contest ? "\u{f0538}" : root.stopwatch ? "\u{f051b}" : "\u{f051f}"
    tipHue: Theme.bright(hue)
    tipTitle: root.plan ? "Contest planned" : root.contest ? "Contest" : root.stopwatch ? "Stopwatch" : Chrono.timers.length > 1 ? "Timers" : "Timer"
    tipLines: root.plan ? ["starts by itself"] : root.contest ? ["ends at " + Qt.formatTime(new Date(Chrono.contestEnd), "HH:mm")]
      : root.stopwatch && Chrono.laps.length === 0 ? [root.still ? "paused" : "running"] : []
    tipRows: root.plan ? Chrono.contestPlans.map(p => [Chrono.contestSpan(p.at, p.min, Chrono.now), p.site])
      : root.contest ? Chrono.contestSites.map(s => [s, "open"])
      : root.stopwatch
      ? (Chrono.laps.length > 0 ? [["Laps", String(Chrono.laps.length)]] : [])
      : Chrono.timers.map(x => [x.name || Chrono.words(x.total),
          x.done ? "time's up" : Chrono.goes(x) ? "ends at " + Qt.formatTime(new Date(x.end), "HH:mm") : "paused"])

    onClicked: if (root.plan) Menus.enter("contest", ""); else if (!root.contest) Menus.showTimers(root.stopwatch)
    onRightClicked: {
      if (root.contest) return
      if (root.stopwatch) Chrono.startStop()
      else if (root.t) Chrono.pause(root.t.id)
    }
  }
}
