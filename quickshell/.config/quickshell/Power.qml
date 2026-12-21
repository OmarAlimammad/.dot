pragma Singleton
// Power.qml — the battery, straight from UPower (no polling). One place for
// the numbers the bar, the settings panel, the low-battery warning and the
// lock screen all show.

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
  id: root

  readonly property UPowerDevice bat: UPower.displayDevice
  readonly property bool present: bat !== null && bat.energyCapacity > 0
  readonly property int capacity: present ? Math.round(bat.energy / bat.energyCapacity * 100) : 0
  readonly property bool charging: bat?.state === UPowerDeviceState.Charging
  readonly property bool full: bat?.state === UPowerDeviceState.FullyCharged
  readonly property bool plugged: !UPower.onBattery

  // yellow at 30% and below, red at 15% and below (only on battery)
  readonly property bool warning: present && !plugged && capacity <= 30
  readonly property bool critical: present && !plugged && capacity <= 15

  // 󰁺 … 󰁹 in tens, 󰂄 while charging
  readonly property string icon: charging ? "\u{f0084}"
    : capacity >= 95 ? "\u{f0079}"
    : String.fromCodePoint(0xf007a + Math.max(0, Math.min(8, Math.floor(capacity / 10) - 1)))

  function duration(seconds) {
    const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60)
    return h > 0 ? `${h} h ${m} min` : `${m} min`
  }
}
