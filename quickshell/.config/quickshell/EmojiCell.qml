// EmojiCell.qml — one emoji in the search's grid (Search.qml).

import QtQuick

MouseArea {
  id: cell

  property string glyph: ""
  property bool selected: false
  signal hovered(point scenePos)
  signal chosen()

  hoverEnabled: true
  onPositionChanged: e => cell.hovered(mapToItem(null, e.x, e.y))
  onClicked: cell.chosen()

  Rectangle {
    anchors.fill: parent
    visible: cell.selected
    color: Theme.alpha(Menus.hue, 0.25)
  }
  Text {
    anchors.centerIn: parent
    text: cell.glyph
    color: Theme.textBody          // the few that aren't in the colour font
    font.pixelSize: 24
    scale: cell.pressed ? 0.88 : 1
    Behavior on scale { Anim { kind: "hover" } }
  }
}
