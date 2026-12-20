// SettingsRow.qml — a line in one of the settings panel's unfolded lists (Wi-Fi
// networks, Bluetooth devices, audio outputs): icon, name, a grey note on the
// right, and on hover an optional small action button ("forget", …).

import QtQuick

Rectangle {
  id: root

  property string icon: ""
  property string title: ""
  property string note: ""
  property bool active: false          // the connected one / the default output
  property color accent: Theme.aquaB
  property string action: ""           // the hover button's word
  property bool dim: false

  signal clicked()
  signal actionClicked()

  readonly property bool hovered: mouse.containsMouse || actMouse.containsMouse

  width: parent?.width ?? 0
  implicitHeight: 32
  color: hovered ? Theme.bg2 : "transparent"

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  Text {
    id: iconText
    x: 10
    width: 20
    anchors.verticalCenter: parent.verticalCenter
    horizontalAlignment: Text.AlignHCenter
    text: root.icon
    color: root.active ? root.accent : Theme.fg4
    font.family: Theme.font
    font.pixelSize: 15
    renderType: Text.NativeRendering
  }

  Text {
    anchors.left: iconText.right
    anchors.leftMargin: 10
    anchors.right: right.left
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    text: root.title
    elide: Text.ElideRight
    color: root.active ? Theme.fg0 : root.dim ? Theme.gray : Theme.fg1
    font.family: Theme.font
    font.pixelSize: 13
    font.bold: root.active
    renderType: Text.NativeRendering
  }

  Item {
    id: right
    anchors.right: parent.right
    anchors.rightMargin: 8
    height: parent.height
    width: root.hovered && root.action !== "" ? actBox.width : noteText.implicitWidth

    Text {
      id: noteText
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: !(root.hovered && root.action !== "")
      text: root.note
      color: root.active ? root.accent : Theme.gray
      font.family: Theme.font
      font.pixelSize: 12
      renderType: Text.NativeRendering
    }

    Rectangle {
      id: actBox
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: root.hovered && root.action !== ""
      width: actText.implicitWidth + 16
      height: 22
      color: actMouse.containsMouse ? Theme.bg4 : Theme.bg3
      Text {
        id: actText
        anchors.centerIn: parent
        text: root.action
        color: Theme.fg1
        font.family: Theme.font
        font.pixelSize: 12
        renderType: Text.NativeRendering
      }
      MouseArea {
        id: actMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.actionClicked()
      }
    }
  }
}
