// Clock.qml — "Sun, 20 Dec 15:16" with a calendar card.
// Over the clock: wheel = previous / next month (or year), right-click = month /
// year view, middle-click = back to today.

import QtQuick
import Quickshell

Module {
  id: root

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  text: Qt.formatDateTime(clock.date, "ddd, dd MMM HH:mm")
  color: Theme.purple

  property bool yearView: false
  property int shift: 0                 // months (month view) or years (year view)
  readonly property date base: clock.date
  readonly property date shown: yearView ? new Date(base.getFullYear() + shift, 0, 1)
                                         : new Date(base.getFullYear(), base.getMonth() + shift, 1)

  onWheelUp: shift -= 1
  onWheelDown: shift += 1
  onRightClicked: { yearView = !yearView; shift = 0 }
  onMiddleClicked: shift = 0
  onHoveredChanged: if (!hovered) { shift = 0; yearView = false }

  tipComponent: Component {
    Tip {
      target: root
      icon: "\u{f00ed}"
      accent: Theme.purpleB
      // Month view: the month's own heading is enough; year view: the year.
      title: root.yearView ? String(root.shown.getFullYear()) : ""
      hint: root.shift !== 0 ? "middle-click  back to today"
          : root.yearView ? "scroll  year  ·  right-click  month"
          : "scroll  month  ·  right-click  year"

      Loader {
        sourceComponent: root.yearView ? yearCal : monthCal
      }
    }
  }

  Component {
    id: monthCal
    Month {
      year: root.shown.getFullYear()
      month: root.shown.getMonth()
      showTitle: true
      showYear: true
    }
  }

  Component {
    id: yearCal
    Grid {
      columns: 3
      columnSpacing: 18
      rowSpacing: 10
      Repeater {
        model: 12
        Month {
          required property int index
          year: root.shown.getFullYear()
          month: index
          showYear: false
        }
      }
    }
  }
}
