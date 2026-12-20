// Clock.qml — "Sun, 20 Dec 15:16" with a calendar tooltip.
// Over the clock: wheel = previous / next month (or year), right-click = month /
// year view, middle-click = back to today. Same as waybar's clock actions.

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
  readonly property int shownYear: yearView ? base.getFullYear() + shift
                                            : new Date(base.getFullYear(), base.getMonth() + shift, 1).getFullYear()
  readonly property int shownMonth: new Date(base.getFullYear(), base.getMonth() + shift, 1).getMonth()

  onWheelUp: shift -= 1
  onWheelDown: shift += 1
  onRightClicked: { yearView = !yearView; shift = 0 }
  onMiddleClicked: shift = 0
  onHoveredChanged: if (!hovered) { shift = 0; yearView = false }

  tipComponent: Component {
    Tip {
      target: root

      Loader {
        sourceComponent: root.yearView ? yearCal : monthCal
      }
    }
  }

  Component {
    id: monthCal
    Month { year: root.shownYear; month: root.shownMonth }
  }

  Component {
    id: yearCal
    Column {
      spacing: 6
      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.shownYear
        color: Theme.yellow
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.bold: true
        renderType: Text.NativeRendering
      }
      Grid {
        columns: 3                    // mode-mon-col in waybar
        columnSpacing: 20
        rowSpacing: 8
        Repeater {
          model: 12
          Month {
            required property int index
            year: root.shownYear
            month: index
            showYear: false
          }
        }
      }
    }
  }
}
