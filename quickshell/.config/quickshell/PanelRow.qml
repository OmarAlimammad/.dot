// PanelRow.qml — a row of the settings panel (Slider.qml), drawn like the menu's
// (SearchRow.qml): a coloured icon, a name, a gray word on the right, and ›
// when it opens a list under it (it turns down while that's open). A click on
// the row opens the list; one on the icon switches the thing on / off, or
// mutes it. Slider.qml is this with a bar in it.

import QtQuick

Item {
  id: root

  property string icon: ""
  property string title: ""
  property string note: ""
  property color hue: Theme.accentDim
  property bool on: true               // off: the icon goes gray
  property bool opens: false           // has a list
  property bool unfolded: false
  property bool iconActs: false        // clicking the icon does something
  property bool selected: false        // the keyboard is on it
  property int noteEdge: opens ? 32 : Theme.sp.md      // between the word and the right edge

  signal clicked()
  signal iconClicked()

  width: parent?.width ?? 0
  implicitHeight: 42

  Rectangle {
    anchors.fill: parent
    color: root.selected ? Theme.bg1
         : root.opens && (mouse.containsMouse || iconMouse.containsMouse) ? Theme.alpha(Theme.bg1, 0.6)
         : Theme.alpha(Theme.bg1, 0)
    Behavior on color { CAnim {} }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.opens
    hoverEnabled: true
    cursorShape: root.opens ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: root.clicked()
  }

  Icon {
    id: mark
    anchors.verticalCenter: parent.verticalCenter
    x: Theme.sp.md + Math.round((24 - width) / 2)
    glyph: root.icon
    size: 18
    color: !root.on ? Theme.textOff : iconMouse.containsMouse ? Theme.textHi : Theme.bright(root.hue)
  }
  MouseArea {
    id: iconMouse
    width: 46
    height: parent.height
    enabled: root.iconActs
    hoverEnabled: true
    cursorShape: root.iconActs ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: root.iconClicked()
  }

  Label {
    id: name
    x: 50
    anchors.verticalCenter: parent.verticalCenter
    text: root.title
    color: root.selected ? Theme.textHi : Theme.textBody
    font.pixelSize: 15
  }

  Label {
    anchors.right: parent.right
    anchors.rightMargin: root.noteEdge
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, root.width - name.x - name.implicitWidth - root.noteEdge - Theme.sp.lg)
    text: root.note
    color: Theme.textLow
    font.pixelSize: Theme.textSm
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
