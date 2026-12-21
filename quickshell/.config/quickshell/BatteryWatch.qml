// BatteryWatch.qml — the low-battery warnings: one notification each time the
// charge drops to 30%, 10% and 5% on battery (critical, so they get through
// do not disturb). Plugging in the charger starts over.

import QtQuick
import Quickshell

Item {
  id: root

  readonly property var levels: [30, 10, 5]
  property int warnedAt: 101            // the lowest level warned about since unplugging

  function check() {
    if (!Power.present || Power.plugged) { warnedAt = 101; return }
    const level = levels.filter(l => Power.capacity <= l).pop()   // the lowest one reached
    if (level === undefined || level >= warnedAt) return
    warnedAt = level
    Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "System", "-i", "battery-low",
      "Battery " + Power.capacity + "%",
      level > 10 ? "Plug in the charger soon." : "Plug in the charger now."])
  }

  Connections {
    target: Power
    function onCapacityChanged() { root.check() }
    function onPluggedChanged() { root.check() }
  }

  Component.onCompleted: check()
}
