pragma Singleton
// Tips.qml — shared tooltip state. The first tooltip waits a moment; once one
// is open, moving along the bar shows the next one right away ("warm"), until
// the mouse has been off every module for a little while.

import QtQuick
import Quickshell

Singleton {
  id: root

  property int open: 0
  property bool warm: false
  readonly property int delay: warm ? 40 : 350

  function opened() { open++; warm = true; cool.stop() }
  function closed() { open = Math.max(0, open - 1); if (open === 0) cool.restart() }

  Timer {
    id: cool
    interval: 400
    onTriggered: root.warm = false
  }
}
