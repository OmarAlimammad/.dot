// Month.qml — one month of the clock's calendar: the title in yellow, weekdays
// in gray, today in an aqua box, like waybar's calendar.

import QtQuick

Column {
  id: root

  required property int year
  required property int month        // 0 … 11
  property bool showYear: true
  readonly property date today: new Date()

  // Sunday or Monday first, from the locale (Qt: Monday = 1 … Sunday = 7)
  readonly property int firstDow: Qt.locale().firstDayOfWeek % 7

  readonly property int lead: (new Date(year, month, 1).getDay() - firstDow + 7) % 7
  readonly property int days: new Date(year, month + 1, 0).getDate()
  readonly property int cells: Math.ceil((lead + days) / 7) * 7

  spacing: 2

  TextMetrics {
    id: ch
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    text: "00"
  }

  Text {
    width: grid.width
    horizontalAlignment: Text.AlignHCenter
    text: Qt.locale().standaloneMonthName(root.month) + (root.showYear ? " " + root.year : "")
    color: Theme.yellow
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.bold: true
    renderType: Text.NativeRendering
  }

  Grid {
    id: grid
    columns: 7
    columnSpacing: ch.advanceWidth / 2
    rowSpacing: 0

    Repeater {
      model: 7
      Text {
        required property int index
        width: ch.advanceWidth
        horizontalAlignment: Text.AlignRight
        text: Qt.locale().standaloneDayName((root.firstDow + index) % 7, Locale.ShortFormat).substr(0, 2)
        color: Theme.gray
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        renderType: Text.NativeRendering
      }
    }

    Repeater {
      model: root.cells
      Rectangle {
        required property int index
        readonly property int day: index - root.lead + 1
        readonly property bool real: day >= 1 && day <= root.days
        readonly property bool isToday: real && day === root.today.getDate()
          && root.month === root.today.getMonth() && root.year === root.today.getFullYear()

        width: ch.advanceWidth
        height: num.implicitHeight
        color: isToday ? Theme.aquaB : "transparent"

        Text {
          id: num
          anchors.right: parent.right
          text: parent.real ? parent.day : ""
          color: parent.isToday ? Theme.bg0 : Theme.fg1
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
          font.bold: parent.isToday
          renderType: Text.NativeRendering
        }
      }
    }
  }
}
