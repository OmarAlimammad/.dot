// Battery.qml — charge in percent, a bolt while charging. Yellow at 30% and
// below, blinking red at 15% and below (only on battery). Click = next power
// profile, right-click = power menu. Straight from UPower: no polling.

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Module {
  id: root

  readonly property UPowerDevice bat: UPower.displayDevice
  readonly property int capacity: bat && bat.energyCapacity > 0
    ? Math.round(bat.energy / bat.energyCapacity * 100) : 0
  readonly property bool charging: bat?.state === UPowerDeviceState.Charging
  readonly property bool plugged: !UPower.onBattery
  readonly property bool critical: !plugged && capacity <= 15
  readonly property bool warning: !plugged && capacity <= 30

  function duration(seconds) {
    const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60)
    return `${h} h ${m} min`
  }

  text: capacity + (charging ? " \u{f0e7}" : "")
  padRight: Theme.pad + 8      // the bar's right edge (margin-right in waybar)
  color: blink ? Theme.bg0
       : critical ? Theme.redB
       : warning ? Theme.yellowB
       : plugged ? Theme.blueB
       : Theme.blue
  tip: charging && bat.timeToFull > 0 ? "Time to full: " + duration(bat.timeToFull)
     : !plugged && bat?.timeToEmpty > 0 ? "Time to empty: " + duration(bat.timeToEmpty)
     : plugged ? "Plugged in" : ""

  // Critical: flash red, once a second.
  property bool blink: false
  Timer {
    interval: 500
    repeat: true
    running: root.critical
    onTriggered: root.blink = !root.blink
    onRunningChanged: if (!running) root.blink = false
  }
  Rectangle {
    z: -1
    x: 0
    width: parent.width - 8
    height: parent.height
    color: Theme.redB
    visible: root.blink
  }

  onClicked: Quickshell.execDetached([Toggles.scripts + "controls.sh", "--cycle-profile"])
  onRightClicked: Quickshell.execDetached(["bash", "-c", "pkill -x rofi || " + Toggles.scripts + "powermenu.sh"])
}
