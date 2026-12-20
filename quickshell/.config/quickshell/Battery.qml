// Battery.qml — the charge, with a bolt while charging. Yellow at 30% and below; at 15%
// and below (on battery) the module pulses red. Hover for the state, time
// left and power profile. Click = next power profile, right-click = power
// menu. Straight from UPower: no polling.

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Module {
  id: root

  readonly property UPowerDevice bat: UPower.displayDevice
  readonly property int capacity: bat && bat.energyCapacity > 0
    ? Math.round(bat.energy / bat.energyCapacity * 100) : 0
  readonly property bool charging: bat?.state === UPowerDeviceState.Charging
  readonly property bool full: bat?.state === UPowerDeviceState.FullyCharged
  readonly property bool plugged: !UPower.onBattery
  readonly property bool critical: !plugged && capacity <= 15
  readonly property bool warning: !plugged && capacity <= 30

  function duration(seconds) {
    const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60)
    return h > 0 ? `${h} h ${m} min` : `${m} min`
  }

  readonly property string profile: {
    switch (PowerProfiles.profile) {
      case PowerProfile.PowerSaver: return "power saver"
      case PowerProfile.Performance: return "performance"
      default: return "balanced"
    }
  }

  text: capacity + (charging ? " \u{f0e7}" : "")
  padRight: Theme.pad + 8      // the bar's right edge (margin-right in waybar)
  color: critical ? Theme.fg0
       : warning ? Theme.yellowB
       : plugged ? Theme.blueB
       : Theme.blue

  // the card's icon: 󰁺 … 󰁹 in tens, 󰂄 while charging
  tipIcon: charging ? "\u{f0084}"
         : capacity >= 95 ? "\u{f0079}"
         : String.fromCodePoint(0xf007a + Math.max(0, Math.min(8, Math.floor(capacity / 10) - 1)))
  tipAccent: critical ? Theme.redB : warning ? Theme.yellowB : Theme.blueB
  tipTitle: "Battery · " + capacity + "%"
  tipMeter: capacity / 100
  tipRows: {
    const r = [["State", charging ? "charging" : full ? "full" : plugged ? "plugged in" : "on battery"]]
    if (charging && bat.timeToFull > 0) r.push(["Full in", duration(bat.timeToFull)])
    if (!plugged && bat?.timeToEmpty > 0) r.push(["Left", duration(bat.timeToEmpty)])
    if (!plugged && bat?.changeRate > 0) r.push(["Using", bat.changeRate.toFixed(1) + " W"])
    r.push(["Profile", profile])
    return r
  }
  tipHint: "click  power profile  ·  right-click  power menu"

  // Critical: a red background that breathes in and out.
  Rectangle {
    id: pulse
    z: -1
    width: parent.width - 8
    height: parent.height
    color: Theme.redB
    opacity: 0
    SequentialAnimation on opacity {
      running: root.critical
      loops: Animation.Infinite
      NumberAnimation { to: 0.9; duration: 600; easing.type: Easing.InOutSine }
      NumberAnimation { to: 0.25; duration: 600; easing.type: Easing.InOutSine }
      onRunningChanged: if (!running) pulse.opacity = 0
    }
  }

  onClicked: Quickshell.execDetached([Toggles.scripts + "controls.sh", "--cycle-profile"])
  onRightClicked: Quickshell.execDetached(["bash", "-c", "pkill -x rofi || " + Toggles.scripts + "powermenu.sh"])
}
