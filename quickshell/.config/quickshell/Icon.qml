// Icon.qml — one Nerd Font glyph (Material Design icons only, the f0xxx
// range), centred by its ink, not its text box: glyphs sit at different
// heights in the font, this puts each one in the middle of its square.
// (Leave `antialiasing` alone: false draws the glyph with jagged edges.)

import QtQuick

Item {
  id: root

  property string glyph: ""
  property int size: Theme.iconSm
  property color color: Theme.textMid
  property bool bold: false
  property bool animateColor: true
  property bool turns: false            // it rotates: drawn smooth, not pixel-snapped

  implicitWidth: Math.max(size, Math.ceil(metrics.tightBoundingRect.width))
  implicitHeight: size

  TextMetrics {
    id: metrics
    font: label.font
    text: root.glyph
  }

  Text {
    id: label
    readonly property rect box: metrics.tightBoundingRect
    readonly property real cx: root.width / 2 - (box.x + box.width / 2)
    readonly property real cy: root.height / 2 - (baselineOffset + box.y + box.height / 2)
    x: root.turns ? cx : Math.round(cx)
    y: root.turns ? cy : Math.round(cy)
    text: root.glyph
    color: root.color
    font.family: Theme.font
    font.pixelSize: root.size
    font.bold: root.bold
    renderType: root.turns ? Text.CurveRendering : Text.NativeRendering
    Behavior on color { enabled: root.animateColor; CAnim {} }
  }
}
