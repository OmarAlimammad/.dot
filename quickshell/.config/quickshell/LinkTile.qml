// LinkTile.qml — Wi-Fi or Bluetooth in the settings panel: a coloured icon, a
// name and what it's connected to. A click opens its list under the tiles; one
// on the icon switches it on / off.

import QtQuick

Rectangle {
  id: root

  property string icon: ""
  property string title: ""
  property string note: ""
  property color hue: Theme.accentDim
  property bool on: true               // off: the icon goes gray
  property bool unfolded: false
  property bool iconActs: false        // clicking the icon does something
  property bool focused: false         // the keyboard is on it

  signal clicked()
  signal iconClicked()

  implicitHeight: 56
  radius: Theme.radius
  color: mouse.pressed ? Theme.controlPressed
       : unfolded || mouse.containsMouse || iconMouse.containsMouse ? Theme.controlHover : Theme.control
  Behavior on color { CAnim {} }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  Icon {
    anchors.verticalCenter: parent.verticalCenter
    x: Theme.sp.md + Math.round((24 - width) / 2)
    glyph: root.icon
    size: Theme.iconLg
    color: !root.on ? Theme.textOff : iconMouse.containsMouse ? Theme.textHi : Theme.bright(root.hue)
  }
  MouseArea {
    id: iconMouse
    width: 46
    height: parent.height
    enabled: root.iconActs
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.iconClicked()
  }

  Column {
    anchors { left: parent.left; leftMargin: 50; right: arrow.left; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
    spacing: Theme.sp.xxs
    Label {
      width: parent.width
      text: root.title
      color: Theme.textHi
      font.bold: true
    }
    Label {
      width: parent.width
      text: root.note
      color: Theme.textMid
      font.pixelSize: Theme.textXs
    }
  }

  Label {
    id: arrow
    anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
    text: "›"
    color: root.unfolded ? Theme.textBody : Theme.textLow
    font.pixelSize: 16
    rotation: root.unfolded ? 90 : 0
    Behavior on rotation { Anim {} }
  }

  FocusRing { shown: root.focused }
}
