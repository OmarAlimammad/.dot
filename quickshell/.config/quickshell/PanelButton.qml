// PanelButton.qml — a small flat button for the notification panel's header.
// `on` lights it up in orange (do not disturb).

import QtQuick

Rectangle {
  id: root

  property string icon: ""
  property string label: ""
  property bool on: false
  signal clicked()

  implicitWidth: row.implicitWidth + 20
  implicitHeight: 26
  color: on ? Qt.rgba(254 / 255, 128 / 255, 25 / 255, 0.18)
       : mouse.containsMouse ? Theme.bg2 : Theme.bg1
  Behavior on color { ColorAnimation { duration: 100 } }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 6
    Text {
      text: root.icon
      color: root.on ? Theme.orangeB : Theme.fg4
      font.family: Theme.font
      font.pixelSize: Theme.textMd
      renderType: Text.NativeRendering
      anchors.verticalCenter: parent.verticalCenter
    }
    Text {
      text: root.label
      color: root.on ? Theme.orangeB : Theme.fg1
      font.family: Theme.font
      font.pixelSize: Theme.textSm
      font.bold: true
      renderType: Text.NativeRendering
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    onClicked: root.clicked()
  }
}
