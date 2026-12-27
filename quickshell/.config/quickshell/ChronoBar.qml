// ChronoBar.qml — next to the bar's clock while it's in use and its panel is
// closed: the stopwatch on the left, the next timer to end on the right
// ("+1" = there are more). Gray while paused, red when the time is up.
// Click = the panel, right-click = pause / go on.

import QtQuick

Row {
  id: root

  property bool stopwatch: false
  readonly property var t: Chrono.lead
  readonly property bool still: stopwatch ? !Chrono.running : t !== null && !t.done && !Chrono.goes(t)

  Reveal { id: reveal; open: !Chrono.open && (root.stopwatch ? Chrono.used : root.t !== null) }
  visible: reveal.alive
  opacity: reveal.progress
  transform: Translate { x: (root.stopwatch ? 1 : -1) * Theme.rise * (1 - reveal.progress) }
  layoutDirection: stopwatch ? Qt.RightToLeft : Qt.LeftToRight

  Separator {}
  Module {
    icon: root.still ? "\u{f03e4}" : root.stopwatch ? "\u{f051b}" : "\u{f051f}"
    text: root.stopwatch ? Chrono.up(Chrono.elapsed)
        : !root.t ? "0:00"
        : Chrono.down(Chrono.left(root.t)) + (Chrono.timers.length > 1 ? " +" + (Chrono.timers.length - 1) : "")
    color: root.still ? Theme.textMid
         : root.stopwatch ? Theme.hue.stopwatch
         : root.t?.done ? Theme.crit : Theme.hue.timer

    tipIcon: root.stopwatch ? "\u{f051b}" : "\u{f051f}"
    tipHue: Theme.bright(root.stopwatch ? Theme.hue.stopwatch : Theme.hue.timer)
    tipTitle: root.stopwatch ? "Stopwatch" : Chrono.timers.length > 1 ? "Timers" : "Timer"
    tipLines: root.stopwatch && Chrono.laps.length === 0 ? [root.still ? "paused" : "running"] : []
    tipRows: root.stopwatch
      ? (Chrono.laps.length > 0 ? [["Laps", String(Chrono.laps.length)]] : [])
      : Chrono.timers.map(x => [x.name || Chrono.words(x.total),
          x.done ? "time's up" : Chrono.goes(x) ? "ends at " + Qt.formatTime(new Date(x.end), "HH:mm") : "paused"])

    onClicked: Chrono.show(root.stopwatch ? "stopwatch" : "timer")
    onRightClicked: if (root.stopwatch) Chrono.startStop(); else if (root.t) Chrono.pause(root.t.id)
  }
}
