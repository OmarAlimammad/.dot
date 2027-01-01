// LockSide.qml — a line in the lock screen's right corner (LockSurface.qml).
// There are a few, one at a time: the one that's `on`.

import QtQuick

Row {
  property bool on: false

  anchors { right: parent.right; bottom: parent.bottom; margins: Math.round(2 * Theme.sp.xl * Lock.scale) }
  height: Math.round(30 * Lock.scale)
  spacing: Theme.sp.xl
  opacity: on ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { Anim { kind: "hover" } }
}
