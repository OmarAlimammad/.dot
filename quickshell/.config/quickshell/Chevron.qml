// Chevron.qml — the ▾ that unfolds a list; it turns over while it's open.

import QtQuick

Icon {
  property bool up: false
  glyph: "\u{f0140}"
  color: up ? Theme.textBody : Theme.textMid
  turns: rotation % 180 !== 0
  rotation: up ? 180 : 0
  Behavior on rotation { Anim {} }
}
