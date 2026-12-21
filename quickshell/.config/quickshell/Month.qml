// Month.qml — one month of the clock's calendar. Today is an aqua square,
// weekends are a shade dimmer, the days around the month are faint.

import QtQuick

Column {
  id: root

  required property int year
  required property int month        // 0 … 11
  property bool showTitle: true
  property bool showYear: true
  readonly property date today: new Date()

  // Sunday or Monday first, from the locale (Qt: Monday = 1 … Sunday = 7)
  readonly property int firstDow: Qt.locale().firstDayOfWeek % 7

  readonly property int lead: (new Date(year, month, 1).getDay() - firstDow + 7) % 7
  readonly property int days: new Date(year, month + 1, 0).getDate()
  readonly property int cells: Math.ceil((lead + days) / 7) * 7
  readonly property int cell: 26

  spacing: 4

  Text {
    visible: root.showTitle
    width: grid.width
    horizontalAlignment: Text.AlignHCenter
    text: Qt.locale().standaloneMonthName(root.month) + (root.showYear ? " " + root.year : "")
    color: Theme.yellow
    font.family: Theme.font
    font.pixelSize: Theme.textMd
    font.bold: true
    renderType: Text.NativeRendering
  }

  Grid {
    id: grid
    columns: 7
    columnSpacing: 0
    rowSpacing: 0

    Repeater {
      model: 7
      Text {
        required property int index
        width: root.cell
        height: 20
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: Qt.locale().standaloneDayName((root.firstDow + index) % 7, Locale.ShortFormat).substr(0, 2)
        color: Theme.gray
        font.family: Theme.font
        font.pixelSize: Theme.textSm
        renderType: Text.NativeRendering
      }
    }

    Repeater {
      model: root.cells
      Rectangle {
        required property int index
        readonly property date d: new Date(root.year, root.month, index - root.lead + 1)
        readonly property bool inMonth: d.getMonth() === root.month
        readonly property bool weekend: d.getDay() === 0 || d.getDay() === 6
        readonly property bool isToday: d.getDate() === root.today.getDate()
          && d.getMonth() === root.today.getMonth() && d.getFullYear() === root.today.getFullYear()

        width: root.cell
        height: 22
        color: isToday && inMonth ? Theme.aquaB : "transparent"

        Text {
          anchors.centerIn: parent
          text: parent.d.getDate()
          color: parent.isToday && parent.inMonth ? Theme.bg0
               : !parent.inMonth ? Theme.bg2
               : parent.weekend ? Theme.fg4
               : Theme.fg1
          font.family: Theme.font
          font.pixelSize: Theme.textMd
          font.bold: parent.isToday && parent.inMonth
          renderType: Text.NativeRendering
        }
      }
    }
  }
}
