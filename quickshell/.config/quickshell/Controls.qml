// Controls.qml — the gear at the bar's right edge: opens the settings panel
// (SettingsPanel.qml) and turns 60° while it's open. Yellow while any toggle
// (do not disturb, caffeine, night light, grayscale) is on, so a forgotten one
// shows.

import QtQuick

Module {
  readonly property bool any: Toggles.on.length > 0 || Notifs.dnd

  icon: "\u{f0493}"
  iconTurned: Settings.open
  active: Settings.open
  padRight: Theme.pad + Theme.sp.sm      // reaches the screen's edge
  color: any ? Theme.warn : Settings.open ? Theme.textBody : Theme.textMid
  onClicked: Settings.toggle()
}
