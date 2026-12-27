// MenuHint.qml — a key and what it does, in the menu's bottom line. Clickable.

import QtQuick

MouseArea {
  id: hint

  property var keys: []
  property string text: ""
  property color hue: Theme.accent
  signal acted()

  implicitWidth: row.implicitWidth
  implicitHeight: Theme.ctl.sm
  hoverEnabled: true
  cursorShape: Qt.PointingHandCursor
  onClicked: hint.acted()

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.sp.xs
    Repeater {
      model: hint.keys
      Chip { required property string modelData; text: modelData; color: Theme.control }
    }
    Label {
      leftPadding: Theme.sp.xxs
      anchors.verticalCenter: parent.verticalCenter
      text: hint.text
      color: hint.containsMouse ? hint.hue : Theme.textLow
      font.pixelSize: Theme.textSm
      Behavior on color { CAnim {} }
    }
  }
}
