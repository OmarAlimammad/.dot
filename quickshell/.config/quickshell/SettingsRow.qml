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
  property bool focused: false         // keyboard focus on the row
  property bool actionFocused: false   // … on its action button

  signal clicked()
  signal actionClicked()

  readonly property bool hovered: mouse.containsMouse || actMouse.containsMouse
  // the action button shows on hover, and while the keyboard is on the row
  readonly property bool showAction: action !== "" && (hovered || focused || actionFocused)

  width: parent?.width ?? 0
  implicitHeight: 32
  color: hovered || focused || actionFocused ? Theme.bg2 : "transparent"

  Rectangle {
    z: 10
    anchors.fill: parent
    color: "transparent"
    border.width: 2
    border.color: Theme.yellowB
    visible: root.focused
  }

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
    font.pixelSize: Theme.iconSm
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
    font.pixelSize: Theme.textMd
    font.bold: root.active
    renderType: Text.NativeRendering
  }

  Item {
    id: right
    anchors.right: parent.right
    anchors.rightMargin: 8
    height: parent.height
    width: root.showAction ? actBox.width : noteText.implicitWidth

    Text {
      id: noteText
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.showAction
      text: root.note
      color: root.active ? root.accent : Theme.gray
      font.family: Theme.font
      font.pixelSize: Theme.textSm
      renderType: Text.NativeRendering
    }

    Rectangle {
      id: actBox
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: root.showAction
      width: actText.implicitWidth + 16
      height: 22
      color: actMouse.containsMouse || root.actionFocused ? Theme.bg4 : Theme.bg3
      border.width: root.actionFocused ? 2 : 0
      border.color: Theme.yellowB
      Text {
        id: actText
        anchors.centerIn: parent
        text: root.action
        color: Theme.fg1
        font.family: Theme.font
        font.pixelSize: Theme.textSm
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
