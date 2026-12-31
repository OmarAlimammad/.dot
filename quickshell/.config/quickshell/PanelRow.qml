// PanelRow.qml — a row of the settings panel (Slider.qml), drawn like the menu's
// (SearchRow.qml): its name in its colour (gray while it's off), a word on the
// right, and › when it opens a list under it (it turns down while that's open).
// A click on the row opens the list; one on the word, or a right-click
// anywhere, switches the thing on / off, or mutes it. Slider.qml is this with a
// bar in it.

import QtQuick

Item {
  id: root

  property string title: ""
  property string note: ""
  property color hue: Theme.accentDim
  property bool on: true               // off: the colour goes
  property bool opens: false           // has a list
  property bool unfolded: false
  property bool switches: false        // can be switched on / off
  property bool selected: false        // the keyboard is on it
  property int noteEdge: opens ? 32 : Theme.sp.md      // between the word and the right edge

  signal clicked()
  signal switched()

  width: parent?.width ?? 0
  implicitHeight: 42

  Rectangle {
    anchors.fill: parent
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
    x: Theme.sp.md
    anchors.verticalCenter: parent.verticalCenter
    text: root.title
    color: !root.on ? Theme.textMid : Theme.bright(root.hue)
    font.pixelSize: 15
  }

  Label {
    anchors.right: parent.right
    anchors.rightMargin: root.noteEdge
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, root.width - name.x - name.implicitWidth - root.noteEdge - Theme.sp.lg)
    text: root.note
    color: word.containsMouse ? Theme.textHi : !root.on ? Theme.textLow : Theme.textBody
    font.pixelSize: Theme.textSm
    Behavior on color { CAnim {} }
  }
  MouseArea {
    id: word
    anchors { right: parent.right; rightMargin: root.noteEdge - Theme.sp.xs }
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
    anchors.right: parent.right
    anchors.rightMargin: Theme.sp.md
    anchors.verticalCenter: parent.verticalCenter
    text: "›"
    color: root.selected || root.unfolded ? Theme.textMid : Theme.textOff
    font.pixelSize: 16
    rotation: root.unfolded ? 90 : 0
    Behavior on rotation { Anim {} }
  }
}
