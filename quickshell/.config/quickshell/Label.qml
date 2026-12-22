// Label.qml — text in the shell's font: body size and colour, plain text,
// elided when it gets a width it doesn't fit (set `width`).

import QtQuick

Text {
  color: Theme.textBody
  font.family: Theme.font
  font.pixelSize: Theme.textMd
  textFormat: Text.PlainText
  elide: Text.ElideRight
  renderType: Text.NativeRendering
}
