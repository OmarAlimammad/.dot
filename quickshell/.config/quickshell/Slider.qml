// Slider.qml — a row of the settings panel with a bar in it that you click,
// drag or scroll: the name, the bar and the value (click: mute, or whatever
// `switched` does). With `opens`, the name and the › unfold a list (the
// outputs, the inputs).

import QtQuick

PanelRow {
  id: root

  property real value: 0              // 0 … 1
  property bool muted: false          // the bar greys out
  property string label: muted ? "muted" : Math.round(value * 100) + "%"

  signal moved(real v)
  signal dragged(bool down)

  readonly property real shown: Math.max(0, Math.min(1, value))
  readonly property bool hot: drag.containsMouse || drag.pressed

  on: !muted
  switches: true
  note: label
  implicitHeight: 38
  noteEdge: 32                         // the numbers stand under each other

  Item {
    id: bar
    x: 132
    width: root.width - x - 82
    height: parent.height

    Rectangle {
      id: track
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      height: Theme.sp.xs + Theme.sp.xxs
      radius: Theme.radiusSm
      color: Theme.track

      Rectangle {
        width: root.shown * parent.width
        height: parent.height
        radius: Theme.radiusSm
        color: root.muted ? Theme.textOff : root.hot ? Theme.bright(root.hue) : root.hue
        Behavior on color { CAnim {} }
        // follows the pointer directly, glides for everything else
        Behavior on width { enabled: !drag.pressed; Anim { kind: "hover" } }
      }
    }

    MouseArea {
      id: drag
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      function at(x) { return Math.max(0, Math.min(1, x / width)) }
      onPressed: e => { root.dragged(true); root.moved(at(e.x)) }
      onPositionChanged: e => { if (pressed) root.moved(at(e.x)) }
      onReleased: root.dragged(false)
      onCanceled: root.dragged(false)
      // 5% per notch; a touchpad adds up its small deltas first
      property real acc: 0
      onWheel: e => {
        acc += e.angleDelta.y
        const n = Math.trunc(acc / 120)
        if (n === 0) return
        acc -= n * 120
        root.moved(Math.max(0, Math.min(1, root.value + n * 0.05)))
      }
      onExited: acc = 0
    }
  }
}
