// Tip.qml — a tooltip under a bar module, styled like waybar's (bg0, 2px bg2
// border, square corners). Shows `text`, or whatever items are put inside it
// (the clock's calendar).

import QtQuick
import Quickshell

PopupWindow {
  id: tip

  required property Item target
  property string text: ""
  default property alias content: extra.data

  // Centered under the target, 6px below the bar's bottom edge.
  anchor.item: target
  anchor.rect.x: 0
  anchor.rect.y: 0
  anchor.rect.width: target.width
  anchor.rect.height: target.height + Theme.border + 6
  anchor.edges: Edges.Bottom
  anchor.gravity: Edges.Bottom

  implicitWidth: box.width
  implicitHeight: box.height
  color: "transparent"
  visible: true

  Rectangle {
    id: box
    width: body.implicitWidth + 2 * (Theme.border + 8)
    height: body.implicitHeight + 2 * (Theme.border + 5)
    color: Theme.bg0
    border.width: Theme.border
    border.color: Theme.bg2

    Column {
      id: body
      anchors.centerIn: parent
      spacing: 0

      Text {
        visible: tip.text !== ""
        text: tip.text
        textFormat: Text.PlainText
        color: Theme.fg1
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        renderType: Text.NativeRendering
      }

      Item {
        id: extra
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
        width: implicitWidth
        height: implicitHeight
      }
    }
  }
}
