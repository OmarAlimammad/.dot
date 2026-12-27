// Module.qml — one bar module: a bold text (the bar has no icons), 8px of
// padding on each side, mouse buttons, the wheel, and a tooltip on hover
// (TipLayer.qml).
//
//   rest      its hue
//   hover     the hue's bright twin
//   pressed   shrinks a little
//   dimmed    40% (nothing to show or control right now)

import QtQuick
import Quickshell

Item {
  id: root

  property string text: ""
  property color color: Theme.textBody
  property color hoverColor: Theme.bright(color)
  property int padLeft: Theme.pad
  property int padRight: Theme.pad
  property int minWidth: 0            // wider than the content: it's centred
  property string reserve: ""         // keep at least this text's width (no jitter)
  property bool dimmed: false

  // The tooltip. Nothing set = none.
  property string tipTitle: ""
  property string tipIcon: ""
  property color tipHue: hoverColor
  property var tipLines: []
  property real tipMeter: -1
  property var tipRows: []
  property Component tipComponent: null   // a whole custom Tip instead
  readonly property bool hasTip: tipComponent !== null || tipTitle !== ""

  readonly property bool hovered: mouse.containsMouse
  readonly property color shownColor: hovered ? hoverColor : color

  signal clicked()
  signal rightClicked()
  signal middleClicked()
  signal wheelUp()
  signal wheelDown()

  implicitWidth: Math.max(minWidth, row.implicitWidth + padLeft + padRight)
  implicitHeight: Theme.barContent

  Row {
    id: row
    x: root.minWidth > 0 ? Math.round((root.width - implicitWidth) / 2) : root.padLeft
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.sp.xs
    opacity: root.dimmed ? Theme.disabled : 1
    scale: mouse.pressed ? 0.92 : 1
    layer.enabled: scale !== 1          // native text doesn't scale cleanly
    layer.smooth: true
    Behavior on opacity { Anim {} }
    Behavior on scale { Anim { kind: "hover" } }

    Label {
      visible: root.text !== ""
      anchors.verticalCenter: parent.verticalCenter
      width: Math.max(implicitWidth, root.reserve !== "" ? Math.ceil(room.advanceWidth) : 0)
      horizontalAlignment: Text.AlignRight
      elide: Text.ElideNone
      text: root.text
      color: root.shownColor
      font.pixelSize: Theme.fontSize
      font.bold: true
      Behavior on color { CAnim {} }
      TextMetrics {
        id: room
        font { family: Theme.font; pixelSize: Theme.fontSize; bold: true }
        text: root.reserve
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    onClicked: e => {
      if (e.button === Qt.RightButton) root.rightClicked()
      else if (e.button === Qt.MiddleButton) root.middleClicked()
      else { Tips.dismiss(); root.clicked() }
    }

    // One step per notch; a touchpad adds up its small deltas first.
    property real acc: 0
    onWheel: w => {
      acc += w.angleDelta.y
      while (acc >= 120) { acc -= 120; root.wheelUp() }
      while (acc <= -120) { acc += 120; root.wheelDown() }
    }

    onContainsMouseChanged: {
      if (containsMouse) Tips.enter(root)
      else { Tips.exit(root); acc = 0 }
    }
  }
}
