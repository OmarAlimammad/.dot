// Tile.qml — a toggle in the settings panel. Two sizes:
//   wide (Wi-Fi, Bluetooth): icon, title and a line under it, and a ▾ on the
//     right that unfolds its list; clicking the rest turns it on / off
//   small (the five toggles, the power row): icon over a short label
// Off = bg1; on = its hue behind it, the icon in the hue's bright twin. Hover
// and press step up from there; `available: false` = 40% and no clicks.

import QtQuick

Item {
  id: root

  property string icon: ""
  property string title: ""
  property string sub: ""
  property bool on: false
  property color hue: Theme.accentDim
  property bool wide: false
  property bool unfolded: false
  property bool focused: false         // keyboard focus on the tile
  property bool chevFocused: false     // … on its ▾
  property bool available: true

  signal clicked()
  signal chevronClicked()

  implicitHeight: 52
  opacity: available ? 1 : Theme.disabled
  Behavior on opacity { Anim {} }

  readonly property int chevWidth: wide ? Theme.ctl.md : 0
  readonly property color iconColor: on ? Theme.bright(hue) : Theme.textMid

  function fill(m) {
    return on ? Theme.onFill(hue, m.containsMouse, m.pressed)
         : m.pressed ? Theme.controlPressed : m.containsMouse ? Theme.controlHover : Theme.control
  }

  Rectangle {
    width: parent.width - root.chevWidth
    height: parent.height
    radius: Theme.radius
    color: root.fill(main)
    Behavior on color { CAnim {} }
  }
  Rectangle {
    visible: root.wide
    anchors.right: parent.right
    width: root.chevWidth
    height: parent.height
    radius: Theme.radius
    color: root.fill(chevMouse)
    Behavior on color { CAnim {} }
  }

  MouseArea {
    id: main
    width: parent.width - root.chevWidth
    height: parent.height
    enabled: root.available
    hoverEnabled: true
    cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: root.clicked()
    FocusRing { shown: root.focused }
  }

  // ── wide ──
  Row {
    visible: root.wide
    x: Theme.sp.md
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.sp.md
    scale: main.pressed ? 0.97 : 1
    layer.enabled: scale !== 1
    layer.smooth: true
    Behavior on scale { Anim { kind: "hover" } }

    Icon {
      id: wideIcon
      anchors.verticalCenter: parent.verticalCenter
      glyph: root.icon
      color: root.iconColor
    }
    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: root.width - root.chevWidth - wideIcon.width - 3 * Theme.sp.md
      spacing: Theme.sp.xxs
      Label {
        width: parent.width
        text: root.title
        color: root.on ? Theme.textHi : Theme.textBody
        font.bold: true
      }
      Label {
        width: parent.width
        visible: text !== ""
        text: root.sub
        color: root.on ? Theme.textMid : Theme.textLow
        font.pixelSize: Theme.textSm
      }
    }
  }

  MouseArea {
    id: chevMouse
    visible: root.wide
    anchors.right: parent.right
    width: root.chevWidth
    height: parent.height
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.chevronClicked()
    Chevron { anchors.centerIn: parent; up: root.unfolded }
    FocusRing { shown: root.chevFocused }
  }

  // ── small ──
  Column {
    visible: !root.wide
    anchors.centerIn: parent
    spacing: Theme.sp.xs + Theme.sp.xxs
    scale: main.pressed ? 0.94 : 1
    layer.enabled: scale !== 1
    layer.smooth: true
    Behavior on scale { Anim { kind: "hover" } }
    Icon {
      anchors.horizontalCenter: parent.horizontalCenter
      glyph: root.icon
      color: root.iconColor
    }
    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      text: root.title
      color: root.on ? Theme.textBody : Theme.textLow
      font.pixelSize: Theme.textXs
      Behavior on color { CAnim {} }
    }
  }
}
