// BatteryWatch.qml — the low-battery warning (was hypr/scripts/battery.sh,
// which checked every 30 s). Reacts to UPower right away: once the battery
// drops to 30% or below while discharging, one critical notification; it can
// warn again after the charger has been plugged in or the charge is back up.
// (In waybar mode bar.sh starts battery.sh instead.)

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Item {
  id: root

  readonly property int threshold: 30
  readonly property UPowerDevice bat: UPower.displayDevice
  readonly property int capacity: bat && bat.energyCapacity > 0
    ? Math.round(bat.energy / bat.energyCapacity * 100) : 100
  readonly property bool low: UPower.onBattery && capacity <= threshold

  property bool warned: false

  onLowChanged: {
    if (!low) { warned = false; return }
    if (warned) return
    warned = true
    Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "System", "-i", "battery-low",
      "Battery Low", "Battery has dropped to " + capacity + "%. Please plug in your charger."])
  }

  // Already low when quickshell starts
  Component.onCompleted: if (low) { warned = false; lowChanged() }
}
