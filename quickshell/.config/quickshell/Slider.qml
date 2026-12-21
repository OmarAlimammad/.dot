// Slider.qml — one line of the settings panel: an icon (click: mute, or
// whatever `iconClicked` does), a bar you click, drag or scroll, the value in
// %, and an optional ▾ that unfolds a list (the outputs).

import QtQuick

Item {
  id: root

  property string icon: ""
  property real value: 0              // 0 … 1
  property bool muted: false          // the bar greys out
  property color accent: Theme.yellow
  property string label: muted ? "muted" : Math.round(value * 100) + "%"
  property bool chevron: false
  property bool unfolded: false
  property bool focused: false         // keyboard focus: ←/→ change it

  signal moved(real v)
  signal iconClicked()
  signal chevronClicked()
  signal dragged(bool down)

  implicitHeight: 30

  Rectangle {
    z: 10
    anchors.fill: parent
    color: "transparent"
    border.width: 2
    border.color: Theme.yellowB
    visible: root.focused
  }

  // the icon: a small square button
  Rectangle {
    id: iconBox
    width: 30
    height: 30
    color: iconMouse.containsMouse ? Theme.bg2 : "transparent"
    Text {
      anchors.centerIn: parent
      text: root.icon
      color: root.muted ? Theme.bg4 : root.accent
      font.family: Theme.font
      font.pixelSize: Theme.iconSm
      renderType: Text.NativeRendering
    }
    MouseArea {
      id: iconMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.iconClicked()
    }
  }

  // the bar
  Item {
    id: bar
    anchors.left: iconBox.right
    anchors.leftMargin: 8
    anchors.right: valueText.left
    anchors.rightMargin: 10
    height: parent.height

    Rectangle {
      id: track
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      height: 6
      color: Theme.bg2

      Rectangle {
        width: Math.max(0, Math.min(1, root.value)) * parent.width
        height: parent.height
        color: root.muted ? Theme.bg4 : root.accent
        Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: 120 } }
      }
    }

    // the handle
    Rectangle {
      readonly property real v: Math.max(0, Math.min(1, root.value))
      x: v * (bar.width - width)
      anchors.verticalCenter: parent.verticalCenter
      width: 6
      height: drag.pressed || drag.containsMouse ? 18 : 14
      color: root.muted ? Theme.bg4 : Theme.fg1
      Behavior on height { NumberAnimation { duration: 100 } }
      Behavior on x { enabled: !drag.pressed; NumberAnimation { duration: 120 } }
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
      onWheel: e => {
        const step = e.angleDelta.y > 0 ? 0.05 : e.angleDelta.y < 0 ? -0.05 : 0
        if (step !== 0) root.moved(Math.max(0, Math.min(1, root.value + step)))
      }
    }
  }

  Text {
    id: valueText
    anchors.right: chev.left
    anchors.verticalCenter: parent.verticalCenter
    width: 46
    horizontalAlignment: Text.AlignRight
    text: root.label
    color: root.muted ? Theme.bg4 : Theme.fg4
    font.family: Theme.font
    font.pixelSize: Theme.textMd
    renderType: Text.NativeRendering
  }

  // ▾ the list
  Rectangle {
    id: chev
    anchors.right: parent.right
    width: root.chevron ? 26 : 4
    height: 30
    color: chevMouse.containsMouse ? Theme.bg2 : "transparent"
    Text {
      visible: root.chevron
      anchors.centerIn: parent
      text: "\u{f0140}"
      color: root.unfolded ? Theme.fg1 : Theme.fg4
      rotation: root.unfolded ? 180 : 0
      font.family: Theme.font
      font.pixelSize: Theme.iconSm
      renderType: Text.NativeRendering
      Behavior on rotation { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
    MouseArea {
      id: chevMouse
      enabled: root.chevron
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.chevronClicked()
    }
  }
}
