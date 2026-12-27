// PanelRule.qml — the thin line between two groups of rows in the settings
// panel, with the air around it.

import QtQuick

Item {
  width: parent?.width ?? 0
  implicitHeight: 2 * Theme.sp.sm + 1
  Rectangle {
    x: Theme.sp.md
    y: Theme.sp.sm
    width: parent.width - 2 * x
    height: 1
    color: Theme.bg1
  }
}
