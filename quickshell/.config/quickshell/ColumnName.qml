// ColumnName.qml — one column's name in the bar (Columns.qml): the app you're
// in there (or were last); only the current column's shows. Going up or down in a stack rolls
// the name the same way; hover lists everything in it, click opens the overview.

import QtQuick

Item {
  id: root

  property var column: null              // see Cols.columns; the last one stays while it goes
  property bool here: false              // it's the one you're in

  property string text: ""
  property string address: ""
  property int count: 1
  onColumnChanged: {
    const c = column
    if (!c) return
    const w = c.wins[c.at]
    if (address !== "" && w.address !== address && w.name !== text) {
      const was = c.wins.findIndex(o => o.address === address)
      if (was >= 0) { old.text = text; roll.way = c.at > was ? 1 : -1; roll.restart() }
    }
    text = w.name
    address = w.address
    count = c.wins.length
  }

  // the first place comes at once, the next ones glide
  property bool placed: false
  function go(to) { x = to; if (!placed) { placed = true; opacity = Qt.binding(() => root.strength) } }
  Behavior on x { enabled: root.placed; Anim { kind: "enter" } }

  readonly property real strength: here ? 1 : 0
  opacity: 0
  Behavior on opacity { Anim { kind: "enter" } }

  readonly property int longest: 200
  readonly property color hue: mouse.containsMouse ? Theme.bright(Theme.hue.columns) : Theme.hue.columns

  implicitWidth: name.width
  width: implicitWidth

  Item {
    id: name
    width: Math.min(label.implicitWidth, root.longest)
    height: parent.height
    clip: roll.running
    Label {
      id: label
      property real shift: 0
      width: parent.width
      anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: shift }
      text: root.text
      color: root.hue
      Behavior on color { CAnim {} }
      font.pixelSize: Theme.fontSize
      font.bold: true
    }
    Label {
      id: old
      property real shift: 0
      visible: roll.running
      opacity: 1 - label.opacity
      anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: shift }
      color: label.color
      font: label.font
    }
    ParallelAnimation {
      id: roll
      property int way: 1                // 1: down the stack, the names move up
      readonly property int far: Math.round(root.height * 0.6)
      Anim { target: label; property: "shift"; from: roll.way * roll.far; to: 0; kind: "enter" }
      Anim { target: label; property: "opacity"; from: 0; to: 1; kind: "enter" }
      Anim { target: old; property: "shift"; from: 0; to: -roll.way * roll.far; kind: "enter" }
    }
  }

  // the tooltip (Tips.qml, TipLayer.qml)
  readonly property bool hasTip: root.text !== ""
  readonly property Component tipComponent: null
  readonly property string tipTitle: count > 1 ? count + " windows" : text
  readonly property var tipLines: (column?.wins ?? []).map(w => (count > 1 ? w.name + ": " : "") + w.title)
  readonly property real tipMeter: -1
  readonly property var tipRows: []

  MouseArea {
    id: mouse
    enabled: root.here
    anchors { fill: parent; leftMargin: -Theme.sp.sm; rightMargin: -Theme.sp.sm }
    hoverEnabled: true
    onClicked: { Tips.dismiss(); Overview.toggle() }
    onContainsMouseChanged: if (containsMouse) Tips.enter(root); else Tips.exit(root)
  }
  Component.onDestruction: Tips.exit(root)
}
