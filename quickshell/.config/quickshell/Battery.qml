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

  // icons only: a small horizontal battery drawn below (the glyphs are
  // vertical and grow with the bolt, so they never matched the others).
  // On battery it's filled to the charge; plugged in, it's an outline with
  // a bolt inside.
  minWidth: 34
  text: ""
  color: critical ? Theme.fg0
       : warning ? Theme.yellowB
       : Theme.blueB

  Item {
    id: cell
    anchors.centerIn: parent
    width: 19
    height: 11

    Rectangle {                      // the body
      id: body
      width: 17
      height: 11
      radius: 2
      color: "transparent"
      border.width: 2
      border.color: root.color
      Behavior on border.color { ColorAnimation { duration: 150 } }

      Rectangle {                    // the charge
        visible: !root.plugged
        x: 3
        y: 3
        width: Math.max(1, Math.round((parent.width - 6) * Math.min(1, root.capacity / 100)))
        height: parent.height - 6
        color: root.color
        Behavior on width { NumberAnimation { duration: 300 } }
      }
    }
    Rectangle {                      // the tip
      x: 17
      y: 3
      width: 2
      height: 5
      color: root.color
    }
    Text {                           // the bolt
      visible: root.plugged
      anchors.centerIn: body
      text: "\u{f140b}"
      color: root.color
      font.family: Theme.font
      font.pixelSize: 12
      font.bold: true
      renderType: Text.NativeRendering
    }
  }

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
