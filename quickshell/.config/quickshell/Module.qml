// Module.qml — one bar module: a bold label with 8px padding on each side,
// mouse buttons and the wheel, and a tooltip after a short hover.
// The quickshell version of a waybar module.

import QtQuick
import Quickshell

Item {
  id: root

  property string text: ""
  property color color: Theme.fg1
  property real textOpacity: 1
  property int padLeft: Theme.pad
  property int padRight: Theme.pad
  property string tip: ""
  // A custom tooltip (a Component that makes a Tip). Replaces `tip`.
  property Component tipComponent: null
  readonly property bool hovered: mouse.containsMouse

  signal clicked()
  signal rightClicked()
  signal middleClicked()
  signal wheelUp()
  signal wheelDown()

  implicitWidth: visible ? label.implicitWidth + padLeft + padRight : 0
  implicitHeight: Theme.barHeight - Theme.border

  Text {
    id: label
    x: root.padLeft
    anchors.verticalCenter: parent.verticalCenter
    text: root.text
    textFormat: Text.PlainText
    color: root.color
    opacity: root.textOpacity
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.bold: true
    renderType: Text.NativeRendering
    Behavior on color { ColorAnimation { duration: 150 } }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    onClicked: e => {
      if (e.button === Qt.RightButton) root.rightClicked()
      else if (e.button === Qt.MiddleButton) root.middleClicked()
      else root.clicked()
    }

    // One step per notch; a touchpad adds up its small deltas first.
    property real acc: 0
    onWheel: w => {
      acc += w.angleDelta.y
      while (acc >= 120) { acc -= 120; root.wheelUp() }
      while (acc <= -120) { acc += 120; root.wheelDown() }
    }

    onContainsMouseChanged: {
      if (containsMouse) tipDelay.restart()
      else { tipDelay.stop(); tipLoader.active = false; acc = 0 }
    }
  }

  Timer {
    id: tipDelay
    interval: 400
    onTriggered: tipLoader.active = root.tip !== "" || root.tipComponent !== null
  }

  LazyLoader {
    id: tipLoader
    active: false
    component: root.tipComponent ?? plainTip
  }

  Component {
    id: plainTip
    Tip { target: root; text: root.tip }
  }
}
