// Clock.qml — "Sunday 17:10". Hover = the full date and time with running
// seconds; click = open / close the calendar (Esc or a click elsewhere closes
// it too).
// With the calendar open, over the clock or the card: wheel = previous / next
// month (or year), right-click = month / year view, middle-click = back to
// today. Right-click with it closed opens the year view.

import QtQuick
import Quickshell

Module {
  id: root

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }
  // ticks only while its card can be seen
  SystemClock {
    id: seconds
    precision: SystemClock.Seconds
    enabled: root.hovered || (Tips.open && Tips.current === root && !root.calendar)
  }

  text: Qt.formatDateTime(clock.date, "dddd HH:mm")
  color: Theme.hue.clock
  hoverColor: Theme.bright(Theme.hue.clock)

  readonly property bool pinned: Tips.pinned && Tips.current === root
  pins: true
  active: pinned

  // What the card shows. It follows `pinned` as the card opens, not as it
  // closes: the calendar stays a calendar on its way out.
  property bool calendar: false
  function pick() { if (Tips.open && Tips.current === root) calendar = Tips.pinned }
  Connections {
    target: Tips
    function onOpenChanged() { root.pick() }
    function onCurrentChanged() { root.pick() }
    function onPinnedChanged() { if (Tips.pinned) root.pick() }
  }

  property bool yearView: false
  property int shift: 0                 // months (month view) or years (year view)
  readonly property date base: clock.date
  readonly property date shown: yearView ? new Date(base.getFullYear() + shift, 0, 1)
                                         : new Date(base.getFullYear(), base.getMonth() + shift, 1)

  function toggle(year) {
    if (!pinned) { shift = 0; yearView = year }
    Tips.toggle(root)
  }
  onClicked: toggle(false)
  onRightClicked: if (pinned) { yearView = !yearView; shift = 0 } else toggle(true)
  onMiddleClicked: shift = 0
  onWheelUp: if (pinned) shift -= 1
  onWheelDown: if (pinned) shift += 1

  tipIcon: "\u{f0954}"
  tipTitle: Qt.formatDateTime(seconds.date, "dd-MMM-yyyy dddd HH:mm:ss")
  tipComponent: calendar ? card : null

  Component {
    id: card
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
