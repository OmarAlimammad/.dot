// Controls.qml — the gear at the bar's right edge: opens the settings panel
// (SettingsPanel.qml) and turns 60° while it's open. Yellow while any toggle
// (do not disturb, caffeine, night light, grayscale) is on, so a forgotten one
// shows.

import QtQuick
import Quickshell

Item {
  id: root
  implicitWidth: gear.implicitWidth
  implicitHeight: Theme.barHeight - Theme.border

  Module {
    id: gear
    text: "\u{f0493}"
    padLeft: 10
    padRight: Theme.pad + 8      // the bar's right edge
    readonly property bool any: Toggles.on.length > 0 || Notifs.dnd
    color: any ? Theme.yellowB : Settings.open || hovered ? Theme.fg1 : Theme.fg4
    onClicked: Settings.toggle()

    textOpacity: 0                 // drawn below, so it can turn

    // The cog turns 60° as the panel opens and back as it closes. It turns
    // around the middle of the glyph's own shape, not of its text box (they
    // differ), so it doesn't wobble.
    TextMetrics {
      id: cogMetrics
      font: cog.font
      text: cog.text
    }
    Text {
      id: cog
      readonly property rect box: cogMetrics.tightBoundingRect
      readonly property real cx: box.x + box.width / 2
      readonly property real cy: baselineOffset + box.y + box.height / 2
      x: Math.round(gear.padLeft + (gear.width - gear.padLeft - gear.padRight) / 2 - cx)
      y: Math.round(gear.height / 2 - cy)
      text: gear.text
      color: gear.color
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
      font.bold: true
      renderType: Text.QtRendering   // stays smooth while rotated
      antialiasing: true
      Behavior on color { ColorAnimation { duration: 150 } }
      transform: Rotation {
        origin.x: cog.cx
        origin.y: cog.cy
        angle: Settings.open ? 60 : 0
        Behavior on angle { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
      }
    }
  }
}
