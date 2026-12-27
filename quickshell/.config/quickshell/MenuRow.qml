// MenuRow.qml — a row of the clipboard and templates lists: the first line of
// it, with a small picture or a colour's swatch before it when it is one.
// (The highlight of the selected one is Menu.qml's: it glides. The whole of
// it, and what else can be done with it: MenuPreview.qml.)

import QtQuick

MouseArea {
  id: row

  required property var item
  property bool selected: false
  signal hovered(point scenePos)
  signal chosen()

  readonly property bool picture: !!item.picture
  readonly property bool swatch: !!item.swatch

  hoverEnabled: true
  onPositionChanged: e => row.hovered(mapToItem(null, e.x, e.y))
  onClicked: row.chosen()

  Rectangle {
    anchors.fill: parent
    color: Theme.controlPressed
    opacity: row.pressed ? 0.5 : 0
    Behavior on opacity { Anim { kind: "hover" } }
  }

  Item {
    id: mark
    x: Theme.sp.md
    anchors.verticalCenter: parent.verticalCenter
    visible: row.picture || row.swatch
    width: row.picture ? 48 : row.swatch ? Theme.iconSm : 0
    height: row.picture ? 24 : Theme.iconSm

    Rectangle {
      anchors.fill: parent
      color: row.swatch ? row.item.swatch : Theme.well
      radius: Theme.radiusSm
    }
    Image {
      anchors.fill: parent
      visible: row.picture
      source: row.picture ? row.item.image : ""
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
    }
  }

  Label {
    anchors { left: parent.left; leftMargin: Theme.sp.md + (mark.visible ? mark.width + Theme.sp.md : 0); right: parent.right; rightMargin: Theme.sp.md }
    anchors.verticalCenter: parent.verticalCenter
    text: row.item.title
    color: row.selected ? Theme.textHi : Theme.textBody
  }
}
