// LockWord.qml — words in a line of the lock screen (LockSurface.qml).

import QtQuick

Label {
  anchors.verticalCenter: parent?.verticalCenter
  font.pixelSize: Math.round(Theme.textLg * Lock.scale)
}
