// LockAct.qml — a word to click on the lock screen (LockSurface.qml), brighter
// under the mouse.

import QtQuick

LockWord {
  id: root

  property bool main: false            // the likely one
  readonly property bool hot: mouse.containsMouse
  signal clicked()

  color: hot || main ? Theme.textHi : Theme.textMid
  font.bold: main
  Behavior on color { CAnim {} }

  MouseArea {
    id: mouse
    anchors { fill: parent; margins: -Theme.sp.sm }
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
