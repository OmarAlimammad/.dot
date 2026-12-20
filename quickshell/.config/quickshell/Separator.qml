// Separator.qml — a small dim dot between the right-hand modules.

import QtQuick

Item {
  implicitWidth: 4 + 2 * Theme.pad
  implicitHeight: Theme.barHeight - Theme.border

  Rectangle {
    anchors.centerIn: parent
    width: 4
    height: 4
    radius: 2
    color: Theme.bg3
  }
}
