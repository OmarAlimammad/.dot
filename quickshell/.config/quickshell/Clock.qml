// Clock.qml — "Sunday 17:10", with a calendar card on hover.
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

  text: Qt.formatDateTime(clock.date, "dddd HH:mm")
  color: Theme.bright(Theme.hue.clock)
  hoverColor: Theme.textHi

  property bool yearView: false
  property int shift: 0                 // months (month view) or years (year view)
  readonly property date base: clock.date
  readonly property date shown: yearView ? new Date(base.getFullYear() + shift, 0, 1)
                                         : new Date(base.getFullYear(), base.getMonth() + shift, 1)

  onWheelUp: shift -= 1
  onWheelDown: shift += 1
  onRightClicked: { yearView = !yearView; shift = 0 }
  onMiddleClicked: shift = 0
  // back to this month once the card is gone (not while it's leaving)
  onHoveredChanged: if (hovered) { shift = 0; yearView = false }

  tipComponent: Component {
    Tip {
      icon: "\u{f00ed}"
      hue: Theme.bright(Theme.hue.clock)
      // Month view: the month's own heading is enough; year view: the year.
      title: root.yearView ? String(root.shown.getFullYear()) : ""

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
      today: clock.date
    }
  }

  Component {
    id: yearCal
    Grid {
      columns: 3
      columnSpacing: Theme.sp.lg
      rowSpacing: Theme.sp.md
      Repeater {
        model: 12
        Month {
          required property int index
          year: root.shown.getFullYear()
          month: index
          showYear: false
          today: clock.date
        }
      }
    }
  }
}
