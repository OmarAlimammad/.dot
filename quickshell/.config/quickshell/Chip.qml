// Chip.qml — a small label in a box: a key of a keybind, the keyboard
// layout, "on" / "off". Not clickable.

import QtQuick

Rectangle {
  id: root

  property string text: ""
  property color textColor: Theme.textBody
  property bool bold: true

  implicitWidth: Math.max(implicitHeight, label.implicitWidth + 2 * Theme.sp.sm - 2)
  implicitHeight: 20
  radius: Theme.radiusSm
  color: Theme.controlHover
  Behavior on color { CAnim {} }

  Label {
    id: label
    anchors.centerIn: parent
    text: root.text
    color: root.textColor
    font.pixelSize: Theme.textXs
    font.bold: root.bold
  }
}
