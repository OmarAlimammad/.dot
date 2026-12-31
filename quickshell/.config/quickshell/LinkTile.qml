// LinkTile.qml — Wi-Fi or Bluetooth in the settings panel: its name, in its
// colour while it's on, and what it's connected to. A click opens its list under
// the tiles (with a button to turn it off); a right-click switches it on / off.

import QtQuick

Rectangle {
  id: root

  property string title: ""
  property string note: ""
  property color hue: Theme.accentDim
  property bool on: true               // off: the colour goes
  property bool unfolded: false
  property bool switches: false        // can be switched on / off
  property bool focused: false         // the keyboard is on it

  signal clicked()
  signal switched()

  implicitHeight: 56
  radius: Theme.radius
  color: mouse.pressed ? Theme.controlPressed
       : unfolded || mouse.containsMouse ? Theme.controlHover : Theme.control
  Behavior on color { CAnim {} }

  MouseArea {
    id: mouse
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: e => {
      if (e.button === Qt.LeftButton) root.clicked()
      else if (root.switches) root.switched()
    }
  }

  Column {
    anchors { left: parent.left; leftMargin: Theme.sp.md; right: arrow.left; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
    spacing: Theme.sp.xxs
    Label {
      width: parent.width
      text: root.title
      color: root.on ? Theme.bright(root.hue) : Theme.textMid
      font.bold: true
    }
    Label {
      width: parent.width
      text: root.note
      color: root.on ? Theme.textBody : Theme.textLow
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
