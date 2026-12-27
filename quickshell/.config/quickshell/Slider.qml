// Slider.qml — one line of the settings panel: an icon (click: mute, or
// whatever `iconClicked` does), a bar you click, drag or scroll, the value in
// %, and an optional ▾ that unfolds a list (the outputs, the inputs).

import QtQuick

Item {
  id: root

  property string icon: ""
  property real value: 0              // 0 … 1
  property bool muted: false          // the bar greys out
  property color hue: Theme.accentDim
  property string label: muted ? "muted" : Math.round(value * 100) + "%"
  property bool chevron: false
  property bool unfolded: false
  property bool focused: false         // keyboard focus: ←/→ change it
  property bool iconActs: true         // clicking the icon does something

  signal moved(real v)
  signal iconClicked()
  signal chevronClicked()
  signal dragged(bool down)

  readonly property real shown: Math.max(0, Math.min(1, value))
  readonly property bool hot: drag.containsMouse || drag.pressed

  implicitHeight: Theme.ctl.md

  Button {
    id: iconBox
    ghost: true
    icon: root.icon
    iconColor: root.muted ? Theme.textOff : Theme.bright(root.hue)
    enabled: root.iconActs
    opacity: 1
    onClicked: root.iconClicked()
  }

  Item {
    id: bar
    anchors.left: iconBox.right
    anchors.leftMargin: Theme.sp.sm
    anchors.right: valueText.left
    height: parent.height

    Rectangle {
      id: track
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      height: Theme.sp.xs + Theme.sp.xxs
      radius: Theme.radiusSm
      color: Theme.track

      Rectangle {
        width: handle.x + handle.width / 2
        height: parent.height
        radius: Theme.radiusSm
        color: root.muted ? Theme.textOff : root.hot ? Theme.bright(root.hue) : root.hue
        Behavior on color { CAnim {} }
      }
    }

    Rectangle {
      id: handle
      x: root.shown * (bar.width - width)
      anchors.verticalCenter: parent.verticalCenter
      width: Theme.sp.xs + Theme.sp.xxs
      height: Theme.sp.lg
      radius: Theme.radiusSm
      color: root.muted ? Theme.textOff : root.hot ? Theme.textHi : Theme.textBody
      scale: drag.pressed ? 1.25 : root.hot ? 1.12 : 1
      Behavior on scale { Anim { kind: "hover" } }
      Behavior on color { CAnim {} }
      // follows the pointer directly, glides for everything else
      Behavior on x { enabled: !drag.pressed; Anim { kind: "hover" } }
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

  Label {
    id: valueText
    anchors.right: chev.left
    anchors.rightMargin: root.chevron ? 0 : Theme.sp.sm
    anchors.verticalCenter: parent.verticalCenter
    width: 52
    horizontalAlignment: Text.AlignRight
    elide: Text.ElideNone
    text: root.label
    color: root.muted ? Theme.textOff : Theme.textMid
  }

  MouseArea {
    id: chev
    anchors.right: parent.right
    width: root.chevron ? Theme.ctl.md : 0
    height: parent.height
    visible: root.chevron
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.chevronClicked()
    Rectangle {
      anchors.fill: parent
      radius: Theme.radius
      color: chev.pressed ? Theme.controlPressed : chev.containsMouse ? Theme.controlHover : Theme.alpha(Theme.controlHover, 0)
      Behavior on color { CAnim {} }
    }
    Chevron { anchors.centerIn: parent; up: root.unfolded }
  }

  FocusRing { shown: root.focused }
}
