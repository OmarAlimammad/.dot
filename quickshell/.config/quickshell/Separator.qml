// Separator.qml — a thin dim line between the right-hand modules.

import QtQuick

Item {
  implicitWidth: 1 + 2 * Theme.pad
  implicitHeight: Theme.barHeight - Theme.border

  Rectangle {
    anchors.centerIn: parent
    width: 1
    height: 14
    color: Theme.bg2
  }
}
