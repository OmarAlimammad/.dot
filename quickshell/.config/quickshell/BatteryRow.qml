// BatteryRow.qml — the top of the settings panel: the charge, how long it lasts
// (or until it's full), how many watts that is, and under it the power modes
// (the menu's: Menus.modes).

import QtQuick

Column {
  id: root

  property int focusIndex: -1          // the mode with keyboard focus
  readonly property var modes: Menus.modes

  // 13200 → "3 h 40", 1500 → "25 min"
  function time(seconds) {
    const m = Math.round(seconds / 60)
    return m >= 60 ? Math.floor(m / 60) + " h " + String(m % 60).padStart(2, "0") : m + " min"
  }

  width: parent?.width ?? 0
  spacing: Theme.sp.md

  Item {
    visible: Power.present
    width: parent.width
    height: 22

    Label {
      id: charge
      anchors.verticalCenter: parent.verticalCenter
      text: Power.capacity + "%"
      color: Power.critical ? Theme.crit : Power.warning ? Theme.orangeB : Theme.bright(Theme.hue.battery)
      font.pixelSize: Theme.textLg
      font.bold: true
    }
    Label {
      anchors { left: charge.right; leftMargin: Theme.sp.md; right: watts.left; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
      readonly property int toFull: Power.bat?.timeToFull ?? 0
      readonly property int toEmpty: Power.bat?.timeToEmpty ?? 0
      text: Power.charging ? (toFull > 0 ? "full in " + root.time(toFull) : "charging")
          : Power.full ? "full"
          : Power.plugged ? "plugged in"
          : toEmpty > 0 ? root.time(toEmpty) + " left" : "on battery"
      color: Theme.textMid
    }
    Label {
      id: watts
      readonly property real rate: Math.abs(Power.bat?.changeRate ?? 0)
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      text: rate >= 0.1 ? rate.toFixed(1) + " W" : ""
      color: Theme.textLow
    }
  }

  Row {
    width: parent.width
    spacing: Theme.sp.xs
    Repeater {
      model: root.modes.length         // by place: a switch only changes the colours
      Button {
        required property int index
        readonly property var mode: root.modes[index] ?? null
        readonly property bool current: mode?.on ?? false
        width: Math.floor((root.width - (root.modes.length - 1) * Theme.sp.xs) / root.modes.length)
        text: (mode?.title ?? "").toLowerCase()
        raised: current                // one shade up, and its name in its colour
        bold: current
        textColor: current || hovered ? Theme.bright(Theme.hue[mode?.key] ?? Theme.accentDim) : Theme.textMid
        focused: index === root.focusIndex
        onClicked: mode?.act()
      }
    }
  }
}
