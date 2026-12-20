// Module.qml — one bar module: a bold label (optionally with an icon in front)
// with 8px padding on each side, mouse buttons and the wheel, and a tooltip
// card (Tip.qml) on hover.

import QtQuick
import Quickshell

Item {
  id: root

  property string text: ""
  property string icon: ""            // drawn before the text, same colour
  property color color: Theme.fg1
  property real textOpacity: 1
  property real textRotation: 0       // degrees, around the text's center
  property int padLeft: Theme.pad
  property int padRight: Theme.pad
  property int minWidth: 0            // wider than the text: the text is centered

  // The tooltip card (see Tip.qml). Nothing set = no tooltip.
  property string tipTitle: ""
  property string tipIcon: ""
  property color tipAccent: color
  property string tip: ""             // plain text
  property real tipMeter: -1
  property var tipRows: []
  property string tipHint: ""
  // A whole custom tooltip (a Component making a Tip): replaces the above.
  property Component tipComponent: null
  readonly property bool hasTip: tipComponent !== null || tipTitle !== "" || tip !== ""

  readonly property bool hovered: mouse.containsMouse

  signal clicked()
  signal rightClicked()
  signal middleClicked()
  signal wheelUp()
  signal wheelDown()

  implicitWidth: visible ? Math.max(minWidth, row.implicitWidth + padLeft + padRight) : 0
  implicitHeight: Theme.barHeight - Theme.border

  Row {
    id: row
    x: root.minWidth > 0 ? Math.round((root.width - implicitWidth) / 2) : root.padLeft
    anchors.verticalCenter: parent.verticalCenter
    spacing: 5
    opacity: root.textOpacity
    Behavior on opacity { NumberAnimation { duration: 150 } }

    Text {
      visible: root.icon !== ""
      text: root.icon
      color: root.color
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
      anchors.verticalCenter: parent.verticalCenter
      renderType: Text.NativeRendering
      Behavior on color { ColorAnimation { duration: 150 } }
    }

    Text {
      visible: root.text !== ""
      text: root.text
      textFormat: Text.PlainText
      color: root.color
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
      font.bold: true
      anchors.verticalCenter: parent.verticalCenter
      renderType: Text.NativeRendering
      rotation: root.textRotation
      antialiasing: true
      Behavior on color { ColorAnimation { duration: 150 } }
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
      if (containsMouse) { tipDelay.interval = Tips.delay; tipDelay.restart() }
      else { tipDelay.stop(); tipLoader.active = false; acc = 0 }
    }
  }

  Timer {
    id: tipDelay
    onTriggered: tipLoader.active = root.hasTip
  }

  LazyLoader {
    id: tipLoader
    active: false
    component: root.tipComponent ?? cardTip
  }

  Component {
    id: cardTip
    Tip {
      target: root
      icon: root.tipIcon
      title: root.tipTitle
      accent: root.tipAccent
      text: root.tip
      meter: root.tipMeter
      rows: root.tipRows
      hint: root.tipHint
    }
  }
}
