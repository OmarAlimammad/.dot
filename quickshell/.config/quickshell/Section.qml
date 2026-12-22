// Section.qml — one block of a DropPanel: it follows the panel in a moment
// after the block above it (Theme.stagger).

import QtQuick

Column {
  required property var host             // the DropPanel
  required property int order
  property int count: 6

  readonly property real part: host.part(order, count)
  opacity: part
  transform: Translate { y: -Theme.rise * (1 - part) }
}
