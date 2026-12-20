// Tip.qml — a tooltip card under a bar module:
//
//   ┌───────────────────────────┐  accent line on top (the module's colour)
//   │ 󰕾  Speakers               │  icon + title
//   │ ▬▬▬▬▬▬▬▬▬▬▬───────        │  meter (optional, 0 … 1)
//   │ Output    Built-in Audio  │  rows: label / value
//   │ ───────────────────────── │
//   │ scroll volume · click mixer│  hint: what the mouse does
//   └───────────────────────────┘
//
// Anything put inside it goes between the rows and the hint (the calendar).
// Fades and slides in.

import QtQuick
import Quickshell

PopupWindow {
  id: tip

  required property Item target
  property string icon: ""
  property string title: ""
  property color accent: Theme.fg4
  property string text: ""
  property real meter: -1
  property color meterColor: accent
  property var rows: []          // [[label, value], …]
  property string hint: ""
  default property alias content: extra.data

  // Centered under the target, 6px below the bar.
  anchor.item: target
  anchor.rect.x: 0
  anchor.rect.y: 0
  anchor.rect.width: target.width
  anchor.rect.height: target.height + Theme.border + 6
  anchor.edges: Edges.Bottom
  anchor.gravity: Edges.Bottom

  implicitWidth: card.width
  implicitHeight: card.height + 6     // room for the slide
  color: "transparent"
  visible: true

  Component.onCompleted: Tips.opened()
  Component.onDestruction: Tips.closed()

  Rectangle {
    id: card
    width: Math.max(170, body.contentWidth + 2 * 14)
    height: body.implicitHeight + 2 * 11 + 2
    color: Theme.bg0
    border.width: Theme.border
    border.color: Theme.bg1

    opacity: 0
    y: -6
    Component.onCompleted: { opacity = 1; y = 0 }
    Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    // accent line along the top
    Rectangle {
      width: parent.width
      height: Theme.border
      color: tip.accent
    }

    Column {
      id: body
      x: 14
      y: 11 + 2
      spacing: 7

      // The widest of the text parts: the meter and the divider stretch to it.
      readonly property real contentWidth: Math.max(142,
        header.visible ? header.implicitWidth : 0,
        txt.visible ? txt.implicitWidth : 0,
        grid.visible ? grid.implicitWidth : 0,
        extra.visible ? extra.implicitWidth : 0,
        hintText.visible ? hintText.implicitWidth : 0)

      Row {
        id: header
        visible: tip.title !== ""
        spacing: 8
        Text {
          visible: tip.icon !== ""
          text: tip.icon
          color: tip.accent
          font.family: Theme.font
          font.pixelSize: 16
          anchors.verticalCenter: parent.verticalCenter
          renderType: Text.NativeRendering
        }
        Text {
          text: tip.title
          textFormat: Text.PlainText
          color: Theme.fg0
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter
          renderType: Text.NativeRendering
        }
      }

      Text {
        id: txt
        visible: tip.text !== ""
        text: tip.text
        textFormat: Text.PlainText
        color: Theme.fg1
        font.family: Theme.font
        font.pixelSize: 13
        lineHeight: 1.15
        renderType: Text.NativeRendering
      }

      Meter {
        visible: tip.meter >= 0
        width: body.contentWidth
        value: tip.meter
        fill: tip.meterColor
      }

      Grid {
        id: grid
        visible: tip.rows.length > 0
        columns: 2
        columnSpacing: 18
        rowSpacing: 3
        Repeater {
          model: tip.rows.length * 2
          Text {
            required property int index
            readonly property bool isLabel: index % 2 === 0
            text: tip.rows[Math.floor(index / 2)][index % 2] ?? ""
            textFormat: Text.PlainText
            color: isLabel ? Theme.gray : Theme.fg1
            font.family: Theme.font
            font.pixelSize: 13
            font.bold: !isLabel
            renderType: Text.NativeRendering
          }
        }
      }

      Item {
        id: extra
        visible: children.length > 0
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
        width: implicitWidth
        height: implicitHeight
      }

      // hint
      Column {
        visible: tip.hint !== ""
        spacing: 6
        Rectangle { width: body.contentWidth; height: 1; color: Theme.bg1 }
        Text {
          id: hintText
          text: tip.hint
          textFormat: Text.PlainText
          color: Theme.gray
          font.family: Theme.font
          font.pixelSize: 12
          renderType: Text.NativeRendering
        }
      }
    }
  }
}
