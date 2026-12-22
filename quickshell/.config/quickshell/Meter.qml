// Meter.qml — a thin level bar (0 … 1): the colour fills a bg2 track and
// slides to new values.

import QtQuick

Rectangle {
  id: root

  property real value: 0
  property color fill: Theme.textMid

  implicitWidth: 144
  implicitHeight: Theme.sp.xs
  color: Theme.track

  Rectangle {
    height: parent.height
    width: parent.width
    color: root.fill
    // scaled, not resized: nothing is laid out again while it moves
    transform: Scale {
      xScale: Math.max(0, Math.min(1, root.value))
      Behavior on xScale { Anim {} }
    }
  }
}
