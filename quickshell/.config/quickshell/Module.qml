// Module.qml — one bar module: an optional glyph, the bold text and an
// optional small glyph after it, 8px of padding on each side,
// mouse buttons, the wheel, and a tooltip on hover (TipLayer.qml).
//
//   rest      its hue
//   hover     the hue's bright twin
//   pressed   shrinks a little
//   active    a line along the bottom, like the active workspace's
//   dimmed    40% (nothing to show or control right now)

import QtQuick
import Quickshell

Item {
  id: root

  property string icon: ""
  property string text: ""
  property string mark: ""            // a small glyph after the text (charging)
  property color color: Theme.textBody
  property color hoverColor: Theme.bright(color)
  property int padLeft: Theme.pad
  property int padRight: Theme.pad
  property int minWidth: 0            // wider than the content: it's centred
  property string reserve: ""         // keep at least this text's width (no jitter)
  property bool active: false
  property bool dimmed: false
  property bool pins: false           // its click toggles its own card (the calendar)
  property bool iconTurned: false     // the gear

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

    Icon {
      visible: root.icon !== ""
      anchors.verticalCenter: parent.verticalCenter
      glyph: root.icon
      size: Theme.fontSize
      bold: true
      color: root.shownColor
      turns: root.iconTurned || rotation !== 0
      rotation: root.iconTurned ? 60 : 0
      Behavior on rotation { Anim { kind: "enter" } }
    }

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

    Icon {
      visible: root.mark !== ""
      anchors.verticalCenter: parent.verticalCenter
      glyph: root.mark
      size: Theme.textMd
      color: root.shownColor
    }
  }

  // active: the line grows from the middle
  Rectangle {
    anchors.bottom: parent.bottom
    x: root.padLeft - Theme.sp.xs
    width: root.width - root.padLeft - root.padRight + 2 * Theme.sp.xs
    height: Theme.line
    color: root.color
    transform: Scale {
      origin.x: (root.width - root.padLeft - root.padRight) / 2 + Theme.sp.xs
      xScale: root.active ? 1 : 0
      Behavior on xScale { Anim {} }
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
      else { if (!root.pins) Tips.dismiss(); root.clicked() }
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
