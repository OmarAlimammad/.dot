// Battery.qml — a battery icon filled to the charge, with a bolt while plugged
// in (the % is in the card and the settings panel). Yellow at 30% and below; at 15%
// and below (on battery) the module pulses red. Hover for the state, time
// left and power profile. Click opens the settings panel, right-click the
// power menu. Straight from UPower: no polling.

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

  // icons only: the battery's fill in tens, with a bolt while plugged in
  readonly property int tens: Math.max(1, Math.min(10, Math.round(capacity / 10)))
  text: plugged
        ? ["\u{f089c}", "\u{f0086}", "\u{f0087}", "\u{f0088}", "\u{f089d}",
           "\u{f0089}", "\u{f089e}", "\u{f008a}", "\u{f008b}", "\u{f0085}"][tens - 1]
        : tens === 10 ? "\u{f0079}"
        : String.fromCodePoint(0xf007a + tens - 1)
  color: critical ? Theme.fg0
       : warning ? Theme.yellowB
       : Theme.fg1

  tipIcon: text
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
    width: parent.width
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
  onRightClicked: Menus.toggle("power")
}
