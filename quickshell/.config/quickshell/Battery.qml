// Battery.qml — the charge, brighter while plugged in. Orange at 30% and
// below (yellow is the volume's); at 15% and below the module pulses red. Hover for the state, time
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

  text: Power.present ? capacity : "–"
  reserve: critical ? "" : "00"       // centred in its red box
  dimmed: !Power.present
  padRight: Theme.pad + Theme.sp.sm      // reaches the screen's edge
  color: critical ? Theme.textHi
       : warning ? Theme.orangeB
       : plugged ? Theme.bright(Theme.hue.battery)
       : Theme.hue.battery
  hoverColor: critical || warning ? color : Theme.bright(Theme.hue.battery)

  tipIcon: Power.icon
  tipHue: critical ? Theme.crit : warning ? Theme.orangeB : Theme.bright(Theme.hue.battery)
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

  // Critical: a red background that breathes in and out (steady with reduced
  // motion, still while the bar is hidden).
  Rectangle {
    id: pulse
    readonly property bool breathing: root.critical && root.visible && Toggles.bar && Theme.motion > 0
    z: -1
    anchors.fill: parent
    anchors.leftMargin: Theme.sp.xs
    anchors.rightMargin: root.padRight - Theme.pad + Theme.sp.xs
    radius: Theme.radiusSm
    color: Theme.red
    opacity: root.critical ? 0.9 : 0
    SequentialAnimation on opacity {
      running: pulse.breathing
      loops: Animation.Infinite
      NumberAnimation { to: 0.35; duration: Theme.dur.breath; easing.type: Easing.InOutSine }
      NumberAnimation { to: 0.9; duration: Theme.dur.breath; easing.type: Easing.InOutSine }
      onRunningChanged: if (!running) pulse.opacity = Qt.binding(() => root.critical ? 0.9 : 0)
    }
  }

  onClicked: Settings.toggle()
}
