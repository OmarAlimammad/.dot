// RowList.qml — the rows of a list in the settings panel that can get long (the
// Wi-Fi networks, the Bluetooth devices). Eight fit; with more it scrolls, and
// half a row at the bottom shows that there are. It follows the keyboard:
// a row calls show() when it gets the outline.

import QtQuick

Flickable {
  id: root

  default property alias rows: col.data
  property int most: 8
  property int extra: 0                 // room for more than rows (the password box)
  readonly property int room: most * Theme.ctl.md + extra

  width: parent?.width ?? 0
  height: contentHeight <= room ? contentHeight : room - Theme.ctl.md / 2
  contentHeight: col.implicitHeight
  clip: true
  interactive: contentHeight > height
  boundsBehavior: Flickable.StopAtBounds
  onVisibleChanged: if (!visible) contentY = 0

  function show(row) {
    if (row.y < contentY) contentY = row.y
    else if (row.y + row.height > contentY + height)
      contentY = Math.min(row.y, row.y + row.height - height)
  }

  Column { id: col; width: root.width }
}
