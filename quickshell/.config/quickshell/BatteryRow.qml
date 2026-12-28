// BatteryRow.qml — the top of the settings panel: the charge, how long it lasts
// (or until it's full), and under it the power modes (the menu's: Menus.modes).

import QtQuick

Column {
  id: root

  property int focusIndex: -1          // the mode with keyboard focus
  readonly property var modes: Menus.modes

  width: parent?.width ?? 0
  spacing: Theme.sp.xs

  Item {
    visible: Power.present
    width: parent.width
    height: Theme.ctl.lg

    Icon {
      anchors.verticalCenter: parent.verticalCenter
      x: Theme.sp.md + Math.round((24 - width) / 2)
      glyph: Power.icon
      size: 22
      color: Power.critical ? Theme.crit : Power.warning ? Theme.orangeB : Theme.bright(Theme.hue.battery)
    }
    Label {
      id: charge
      x: 50
      anchors.verticalCenter: parent.verticalCenter
      text: Power.capacity + "%"
      color: Power.critical ? Theme.crit : Theme.textHi
      font.pixelSize: 24
      font.bold: true
    }
    Label {
      anchors { left: charge.right; leftMargin: Theme.sp.lg; right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
      horizontalAlignment: Text.AlignRight
      readonly property int toFull: Power.bat?.timeToFull ?? 0
      readonly property int toEmpty: Power.bat?.timeToEmpty ?? 0
      text: Power.charging ? "charging" + (toFull > 0 ? " · full in " + Power.duration(toFull) : "")
          : Power.full ? "full"
          : Power.plugged ? "plugged in"
          : "on battery" + (toEmpty > 0 ? " · " + Power.duration(toEmpty) + " left" : "")
      color: Theme.textLow
      font.pixelSize: Theme.textSm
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
        width: Math.floor((root.width - (root.modes.length - 1) * Theme.sp.xs) / root.modes.length)
        icon: mode?.glyph ?? ""
        text: mode?.key === "saver" ? "Saver" : mode?.title ?? ""
        textColor: on ? Theme.bright(hue) : hovered ? Theme.textHi : Theme.textMid
        on: mode?.on ?? false
        hue: Theme.hue[mode?.key] ?? Theme.accentDim
        focused: index === root.focusIndex
        onClicked: mode?.act()
      }
    }
  }
}
