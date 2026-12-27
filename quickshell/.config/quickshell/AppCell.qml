// AppCell.qml — one app in the menu's grids (Menu.qml): its icon, its name.

import QtQuick

MouseArea {
  id: app

  property var item: null
  property bool selected: false
  signal hovered(point scenePos)
  signal chosen(bool fresh)            // with Ctrl: a new window

  hoverEnabled: true
  onPositionChanged: e => app.hovered(mapToItem(null, e.x, e.y))
  onClicked: e => app.chosen((e.modifiers & Qt.ControlModifier) !== 0)

  Image {
    x: Math.round((parent.width - width) / 2)
    y: Theme.sp.sm + Theme.sp.xxs
    width: 42
    height: 42
    source: app.item?.image ?? ""
    sourceSize: Qt.size(2 * width, 2 * height)
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    opacity: app.item?.hidden ? 0.5 : 1
    scale: app.pressed ? 0.92 : 1
    Behavior on scale { Anim { kind: "hover" } }
  }
  Label {
    x: Theme.sp.xs
    y: 58
    width: parent.width - 2 * x
    horizontalAlignment: Text.AlignHCenter
    text: app.item?.title ?? ""
    color: app.selected ? Theme.textHi : Theme.textBody
    font.pixelSize: Theme.textSm
    lineHeight: 0.95
    wrapMode: Text.Wrap
    maximumLineCount: 2
  }
}
