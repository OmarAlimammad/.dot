// EmojiCell.qml — one emoji in the emoji menu's grid (Menu.qml).
// (A file of its own: as an inline component in Menu.qml, quickshell loaded
// it on a fresh start but not on a reload.)

import QtQuick

MouseArea {
  id: cell

  property string glyph: ""
  signal hovered(point scenePos)
  signal chosen()

  hoverEnabled: true
  onPositionChanged: e => cell.hovered(mapToItem(null, e.x, e.y))
  onClicked: cell.chosen()

  Text {
    anchors.centerIn: parent
    text: cell.glyph
    color: Theme.textBody          // the few that aren't in the colour font
    font.pixelSize: 24
    scale: cell.pressed ? 0.88 : 1
    Behavior on scale { Anim { kind: "hover" } }
  }
}
