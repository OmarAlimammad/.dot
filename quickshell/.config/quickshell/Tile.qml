// Tile.qml — a toggle in the settings panel. Two sizes:
//   wide (Wi-Fi, Bluetooth): icon, title and a line under it, and a ▾ on the
//     right that unfolds its list; clicking the rest turns it on / off
//   small (the five toggles): icon over a short label
// Off = bg1 and dim; on = bg2, the icon in its colour and a line on top.

import QtQuick

Rectangle {
  id: root

  property string icon: ""
  property string title: ""
  property string sub: ""
  property bool on: false
  property color accent: Theme.yellowB
  property bool wide: false
  property bool unfolded: false
  property bool focused: false         // keyboard focus on the tile
  property bool chevFocused: false     // … on its ▾

  signal clicked()
  signal chevronClicked()

  implicitHeight: wide ? 50 : 54
  color: main.containsMouse || chevMouse.containsMouse
         ? (on ? Theme.bg3 : Theme.bg2) : on ? Theme.bg2 : Theme.bg1
  Behavior on color { ColorAnimation { duration: 120 } }

  // the "on" line along the top
  Rectangle {
    width: parent.width
    height: 2
    color: root.accent
    opacity: root.on ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 } }
  }

  // keyboard focus (SettingsPanel's arrow keys): a yellow outline
  Rectangle {
    z: 10
    anchors.fill: parent
    anchors.rightMargin: root.wide ? chev.width : 0
    color: "transparent"
    border.width: 2
    border.color: Theme.yellowB
    visible: root.focused
  }

  MouseArea {
    id: main
    anchors.fill: parent
    anchors.rightMargin: root.wide ? chev.width : 0
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  // ── wide ──
  Row {
    visible: root.wide
    x: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 11
    width: parent.width - x - chev.width - 4

    Text {
      anchors.verticalCenter: parent.verticalCenter
      width: 20
      horizontalAlignment: Text.AlignHCenter
      text: root.icon
      color: root.on ? root.accent : Theme.fg4
      font.family: Theme.font
      font.pixelSize: Theme.iconSm
      renderType: Text.NativeRendering
    }
    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - 31
      spacing: 1
      Text {
        width: parent.width
        text: root.title
        elide: Text.ElideRight
        color: root.on ? Theme.fg0 : Theme.fg1
        font.family: Theme.font
        font.pixelSize: Theme.textMd
        font.bold: true
        renderType: Text.NativeRendering
      }
      Text {
        width: parent.width
        visible: text !== ""
        text: root.sub
        elide: Text.ElideRight
        color: Theme.gray
        font.family: Theme.font
        font.pixelSize: Theme.textSm
        renderType: Text.NativeRendering
      }
    }
  }

  Rectangle {
    id: chev
    visible: root.wide
    anchors.right: parent.right
    width: 30
    height: parent.height
    color: chevMouse.containsMouse ? (root.on ? Theme.bg4 : Theme.bg3) : "transparent"
    Rectangle {           // a thin divider
      width: 1
      height: parent.height - 18
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.bg3
    }
    Text {
      anchors.centerIn: parent
      text: "\u{f0140}"
      color: root.unfolded ? Theme.fg1 : Theme.fg4
      rotation: root.unfolded ? 180 : 0
      font.family: Theme.font
      font.pixelSize: Theme.iconSm
      renderType: Text.NativeRendering
      Behavior on rotation { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
    Rectangle {
      z: 10
      anchors.fill: parent
      color: "transparent"
      border.width: 2
      border.color: Theme.yellowB
      visible: root.chevFocused
    }
    MouseArea {
      id: chevMouse
      anchors.fill: parent
      enabled: root.wide
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.chevronClicked()
    }
  }

  // ── small ──
  Column {
    visible: !root.wide
    anchors.centerIn: parent
    spacing: 4
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: root.icon
      color: root.on ? root.accent : Theme.fg4
      opacity: root.on ? 1 : 0.6
      font.family: Theme.font
      font.pixelSize: Theme.iconSm
      renderType: Text.NativeRendering
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: root.title
      color: root.on ? Theme.fg1 : Theme.gray
      font.family: Theme.font
      font.pixelSize: Theme.textXs
      renderType: Text.NativeRendering
    }
  }
}
