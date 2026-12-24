// StatTile.qml — a number in the system panel: what it is, how much, a note,
// and under it the last minute as bars (`past`) or a level (`level`).

import QtQuick

Rectangle {
  id: root

  property string icon: ""
  property string title: ""
  property string value: ""
  property string note: ""
  property color hue: Theme.accentDim
  property color valueColor: Theme.bright(hue)     // the caller's warning colour
  property var past: []                  // 0 … 1, newest last
  property real level: -1                // 0 … 1 instead of the bars
  property bool clickable: false
  property bool on: false                // the apps are sorted by it
  property bool focused: false
  signal clicked()

  implicitHeight: 96
  radius: Theme.radius
  color: on ? Theme.onFill(hue, mouse.containsMouse, mouse.pressed)
       : mouse.pressed ? Theme.controlPressed : mouse.containsMouse ? Theme.controlHover : Theme.control
  Behavior on color { CAnim {} }

  Row {
    x: Theme.sp.md
    y: Theme.sp.md - Theme.sp.xxs
    spacing: Theme.sp.sm
    Icon {
      anchors.verticalCenter: parent.verticalCenter
      glyph: root.icon
      color: Theme.bright(root.hue)
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: root.title
      color: root.on ? Theme.textBody : Theme.textMid
      font.pixelSize: Theme.textSm
    }
  }
  Label {
    id: number
    x: Theme.sp.md
    y: Theme.sp.md + Theme.iconSm + Theme.sp.xs
    text: root.value
    color: root.valueColor
    font.pixelSize: Theme.textLg
    font.bold: true
    Behavior on color { CAnim {} }
  }
  Label {
    anchors { right: parent.right; rightMargin: Theme.sp.md; left: number.right; leftMargin: Theme.sp.sm; baseline: number.baseline }
    horizontalAlignment: Text.AlignRight
    text: root.note
    color: Theme.textLow
    font.pixelSize: Theme.textXs
  }

  // the last minute; new ones come in on the right
  Item {
    id: graph
    visible: root.level < 0
    anchors.bottom: parent.bottom
    width: parent.width
    height: 30
    readonly property real step: width / Sys.samples
    Repeater {
      model: Sys.samples
      Rectangle {
        required property int index
        readonly property int at: root.past.length - Sys.samples + index
        x: Math.round(index * graph.step)
        width: Math.round((index + 1) * graph.step) - x - 1
        height: at < 0 ? 0 : Math.max(Theme.line, Math.round(root.past[at] * graph.height))
        anchors.bottom: parent.bottom
        color: Theme.alpha(Theme.bright(root.hue), index === Sys.samples - 1 ? 0.9 : 0.35)
      }
    }
  }
  Meter {
    visible: root.level >= 0
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.sp.md }
    value: root.level
    fill: root.valueColor
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.clickable
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
  FocusRing { shown: root.focused }
}
