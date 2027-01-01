// PanelRow.qml — a row of the settings panel (Slider.qml): a name, a word on
// the right in its colour (gray while it's off), and when it opens a list under
// it a › after the name, under the mouse (it turns down while that's open). A click on
// the row opens the list; one on the word, or a right-click anywhere, switches
// the thing on / off, or mutes it. Slider.qml is this with a bar in it.

import QtQuick

Item {
  id: root

  property string title: ""
  property string note: ""
  property color hue: Theme.accentDim
  property bool on: true               // off: the word goes gray
  property bool opens: false           // has a list
  property bool unfolded: false
  property bool switches: false        // can be switched on / off
  property bool selected: false        // the keyboard is on it

  signal clicked()
  signal switched()

  width: parent?.width ?? 0
  implicitHeight: 36

  Rectangle {
    anchors { fill: parent; leftMargin: -Theme.sp.sm; rightMargin: -Theme.sp.sm }
    color: root.selected ? Theme.bg1
         : mouse.containsMouse || word.containsMouse ? Theme.alpha(Theme.bg1, 0.6)
         : Theme.alpha(Theme.bg1, 0)
    Behavior on color { CAnim {} }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.opens || root.switches
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: e => {
      if (root.switches && (e.button === Qt.RightButton || !root.opens)) root.switched()
      else if (e.button === Qt.LeftButton) root.clicked()
    }
  }

  Label {
    id: name
    anchors.verticalCenter: parent.verticalCenter
    text: root.title
    color: root.selected ? Theme.textHi : Theme.textBody
  }

  Label {
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, root.width - name.implicitWidth - Theme.sp.lg)
    text: root.note
    color: word.containsMouse ? Theme.textHi : !root.on ? Theme.textLow : Theme.bright(root.hue)
    font.pixelSize: Theme.textSm
    Behavior on color { CAnim {} }
  }
  MouseArea {
    id: word
    anchors { right: parent.right; rightMargin: -Theme.sp.xs }
    width: 48                          // the longest one ("muted", "3400K") and a little
    height: parent.height
    enabled: root.switches
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.switched()
  }

  Label {
    visible: root.opens
    anchors.left: name.right
    anchors.leftMargin: Theme.sp.sm
    anchors.verticalCenter: parent.verticalCenter
    text: "›"
    color: Theme.textMid
    opacity: root.selected || root.unfolded || mouse.containsMouse ? 1 : 0
    Behavior on opacity { Anim { kind: "hover" } }
    font.pixelSize: 16
    rotation: root.unfolded ? 90 : 0
    Behavior on rotation { Anim {} }
  }
}
