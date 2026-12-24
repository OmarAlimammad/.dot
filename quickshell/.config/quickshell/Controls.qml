// Controls.qml — the gear at the bar's right edge: opens the settings panel
// (SettingsPanel.qml) and turns 60° while it's open. Blue while any toggle
// (do not disturb, caffeine, night light, grayscale) is on, so a forgotten one
// shows; hover says which.

import QtQuick

Module {
  readonly property bool any: Toggles.on.length > 0 || Notifs.dnd

  icon: "\u{f0493}"
  iconTurned: Settings.open
  active: Settings.open
  padRight: Theme.pad + Theme.sp.sm      // reaches the screen's edge
  color: any || Settings.open ? Theme.blueB : Theme.textMid
  hoverColor: Theme.textBody             // the blue is a bright one already: it has no brighter twin
  onClicked: Settings.toggle()

  // on in the toggle's own colour, off faint
  function row(name, on, hue, value) {
    return [name, on ? value ?? "on" : "off", on ? Theme.bright(hue) : Theme.textOff]
  }
  tipIcon: icon
  tipHue: any ? Theme.blueB : Theme.textMid
  tipTitle: "Settings"
  tipRows: [
    row("Do not disturb", Notifs.dnd, Theme.hue.dnd),
    row("Caffeine", Toggles.caffeine, Theme.hue.caffeine),
    row("Night light", Toggles.night, Theme.hue.night, Toggles.nightLevel + " K"),
    row("Grayscale", Toggles.grayscale, Theme.hue.grayscale),
  ]
}
