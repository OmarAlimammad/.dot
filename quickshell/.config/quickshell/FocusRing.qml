// FocusRing.qml — the keyboard-focus outline (the settings panel's arrow
// keys): a 2px accent ring over its parent, fading in.

import QtQuick

Rectangle {
  property bool shown: false

  anchors.fill: parent
  z: 10
  color: "transparent"
  radius: Theme.radius
  border.width: Theme.line
  border.color: Theme.accent
  opacity: shown ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { Anim { kind: "hover" } }
}
