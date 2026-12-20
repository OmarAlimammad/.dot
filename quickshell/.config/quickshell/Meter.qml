// Meter.qml — a thin level bar (0 … 1): the colour fills a bg2 track and
// slides to new values.

import QtQuick

Rectangle {
  id: root

  property real value: 0
  property color fill: Theme.fg4

  implicitWidth: 142
  implicitHeight: 4
  color: Theme.bg2

  Rectangle {
    height: parent.height
    width: parent.width * Math.max(0, Math.min(1, root.value))
    color: root.fill
    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
  }
}
