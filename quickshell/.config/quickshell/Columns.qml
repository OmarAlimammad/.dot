// Columns.qml — the name of the window you're in, right of the workspaces.
// It moves the way you do: SUPER + H / L rolls it sideways to the next
// column's, SUPER + J / K up or down in a stack (ColumnName.qml). On an
// empty workspace there's nothing, not even the separator (Bar.qml).
//
// Wheel = the column on the left / right, hover = the window's title,
// click = the overview.
// What it shows: Cols.qml.

import QtQuick
import Quickshell

Item {
  id: root

  implicitWidth: 224
  implicitHeight: Theme.barContent
  clip: true

  // Every column has its name here, but only the one you're in shows: the
  // others wait out of sight on the side they'd come from.
  function place() {
    const cur = Cols.current
    for (let i = 0; i < names.count; i++) {
      const it = names.itemAt(i)
      const at = it ? Cols.columns.findIndex(c => c.key === it.modelData) : -1
      if (at < 0 || cur < 0) continue
      it.here = at === cur
      it.go(Theme.pad + Math.sign(at - cur) * Theme.sp.xl)
    }
  }
  function soon() { Qt.callLater(place) }
  Connections {
    target: Cols
    function onColumnsChanged() { root.soon() }
    function onCurrentChanged() { root.soon() }
  }

  Repeater {
    id: names
    model: ScriptModel { values: Cols.columns.map(c => c.key) }
    onItemAdded: root.soon()
    ColumnName {
      required property string modelData
      column: Cols.byKey[modelData] ?? null
      height: root.height
    }
  }

  // the mouse wheel only; the name has the hover and the click
  MouseArea {
    anchors.fill: parent
    z: -1
    property real acc: 0
    onWheel: w => {
      acc += w.angleDelta.y
      while (acc >= 120) { acc -= 120; Cols.step("left") }
      while (acc <= -120) { acc += 120; Cols.step("right") }
    }
  }
}
