// Clock.qml — "17:10". Hover = the full date and time with running seconds,
// and the next event; click = open / close the calendar (CalendarPanel.qml),
// right-click = the timer and stopwatch (ChronoPanel.qml).

import QtQuick
import Quickshell

Module {
  id: root

  // ticks only while its card can be seen
  SystemClock {
    id: seconds
    precision: SystemClock.Seconds
    enabled: root.hovered || (Tips.open && Tips.current === root)
  }

  text: Qt.formatDateTime(Cal.now, "HH:mm")
  color: Theme.hue.clock
  hoverColor: Theme.bright(Theme.hue.clock)

  onClicked: Cal.toggle(false)
  onRightClicked: Chrono.toggle()     // (while a timer rings: stops it)

  tipIcon: "\u{f0954}"
  tipTitle: Qt.formatDateTime(seconds.date, "dd-MMM-yyyy dddd HH:mm:ss")
  tipLines: Cal.nextUp !== "" ? [Cal.nextUp] : []
}
