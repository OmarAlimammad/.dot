// Month.qml — a small month in the calendar's year view: a tile to click.
// Today is an accent square, weekends are a shade dimmer, days with events
// are purple.

import QtQuick
import "calendar.js" as C

Rectangle {
  id: root

  required property int year
  required property int month            // 0 … 11
  property bool selected: false
  readonly property bool current: Cal.today.slice(0, 7) === C.key(new Date(year, month, 1)).slice(0, 7)

  signal clicked()

  // weeks start on Monday, whatever the locale says (getDay: Sunday = 0)
  readonly property int lead: (new Date(year, month, 1).getDay() + 6) % 7
  readonly property int cellW: 22
  readonly property int cellH: 20

  implicitWidth: 7 * cellW + 2 * Theme.sp.sm
  implicitHeight: title.height + 6 * cellH + 2 * Theme.sp.sm
  radius: Theme.radius
  color: mouse.pressed ? Theme.controlPressed : mouse.containsMouse ? Theme.controlHover : Theme.control
  Behavior on color { CAnim {} }

  Label {
    id: title
    x: Theme.sp.sm + 5
    y: Theme.sp.sm - 2
    height: Theme.ctl.sm
    verticalAlignment: Text.AlignVCenter
    text: Qt.locale().standaloneMonthName(root.month)
    color: root.current ? Theme.accent : Theme.textHi
    font.bold: true
  }

  Grid {
    x: Theme.sp.sm
    y: title.y + title.height
    columns: 7
    Repeater {
      model: root.lead + C.daysIn(root.year, root.month)
      Rectangle {
        required property int index
        readonly property int n: index - root.lead + 1
        readonly property string day: n > 0 ? C.key(new Date(root.year, root.month, n)) : ""
        readonly property bool today: day === Cal.today
        width: root.cellW
        height: root.cellH
        radius: Theme.radiusSm
        color: today ? Theme.accent : "transparent"
        Label {
          readonly property bool busy: parent.day !== "" && Cal.on(parent.day).length > 0
          anchors.centerIn: parent
          visible: parent.n > 0
          text: parent.n
          color: parent.today ? Theme.bg0
               : busy ? Theme.bright(Theme.hue.clock)
               : parent.index % 7 > 4 ? Theme.textLow : Theme.textBody
          font.pixelSize: Theme.textXs
          font.bold: parent.today || busy
        }
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
  FocusRing { shown: root.selected }
}
