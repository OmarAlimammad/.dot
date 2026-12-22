// Separator.qml — a small dim square between the right-hand modules.

import QtQuick

Item {
  implicitWidth: dot.width + 2 * Theme.pad
  implicitHeight: Theme.barContent

  Rectangle {
    id: dot
    anchors.centerIn: parent
    width: Theme.sp.xs
    height: width
    radius: Theme.radiusSm
    color: Theme.bg3
  }
}
