// DayCell.qml — a day in the calendar's month: a tile with the number, and a
// dot for each event (three at most). Today is the accent, weekends are a
// shade dimmer, the days around the month have no tile.

import QtQuick

Rectangle {
  id: root

  required property string day           // "2026-12-24"
  property bool inMonth: true
  property bool weekend: false
  readonly property bool today: day === Cal.today
  readonly property int count: Cal.on(day).length
  readonly property bool hovered: mouse.containsMouse

  signal clicked()

  radius: Theme.radius
  color: today && inMonth ? (mouse.pressed ? Theme.accentDim : Theme.accent)
       : mouse.pressed ? Theme.controlPressed
       : hovered ? Theme.controlHover
       : Theme.alpha(Theme.control, inMonth ? 1 : 0)
  Behavior on color { CAnim {} }

  Label {
    anchors.centerIn: parent
    text: parseInt(root.day.slice(8))
    color: root.today && root.inMonth ? Theme.bg0
         : !root.inMonth ? Theme.bg3
         : root.weekend ? Theme.textMid : Theme.textBody
    font.pixelSize: Theme.fontSize
    font.bold: root.today || root.count > 0
  }

  Row {
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.sp.xs + 1 }
    spacing: 3
    opacity: root.inMonth ? 1 : Theme.disabled
    Repeater {
      model: Math.min(3, root.count)
      Rectangle {
        width: Theme.sp.xs
        height: width
        radius: Theme.radiusSm
        color: root.today && root.inMonth ? Theme.bg0 : Theme.bright(Theme.hue.clock)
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
}
