// Battery.qml — the charge, with a bolt while charging. Yellow at 30% and below; at 15%
// and below (on battery) the module pulses red. Hover for the state, time
// left and power profile. Click opens the settings panel (lock, suspend,
// reboot … are in there too). Straight from UPower: no polling.

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Module {
  id: root

  readonly property UPowerDevice bat: Power.bat
  readonly property int capacity: Power.capacity
  readonly property bool charging: Power.charging
  readonly property bool full: Power.full
  readonly property bool plugged: Power.plugged
  readonly property bool critical: Power.critical
  readonly property bool warning: Power.warning
  function duration(seconds) { return Power.duration(seconds) }

  readonly property string profile: {
    switch (PowerProfiles.profile) {
      case PowerProfile.PowerSaver: return "power saver"
      case PowerProfile.Performance: return "performance"
      default: return "balanced"
    }
  }

  text: capacity + (charging ? " \u{f0e7}" : "")
  color: critical ? Theme.fg0
       : warning ? Theme.yellowB
       : plugged ? Theme.blueB
       : Theme.blue

  tipIcon: Power.icon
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

  onClicked: Settings.toggle()
}
