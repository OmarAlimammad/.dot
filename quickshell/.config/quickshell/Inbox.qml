// Inbox.qml — the bell in the bar, next to the gear. Shows how many
// notifications are waiting (hidden when there are none and do-not-disturb is
// off); crossed out and orange in do-not-disturb. Click = the history panel,
// right-click = do not disturb.

import QtQuick
import Quickshell

Module {
  id: root

  readonly property int count: Notifs.history.length

  visible: count > 0 || Notifs.dnd
  icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
  text: count > 0 ? count : ""
  color: Notifs.dnd ? Theme.orangeB : Notifs.panelOpen ? Theme.fg1 : Theme.fg4

  tipIcon: icon
  tipAccent: Theme.aqua
  tipTitle: count === 0 ? "No notifications"
          : count === 1 ? "1 notification" : count + " notifications"
  tip: {
    const latest = Notifs.history.slice(0, 3).map(n =>
      "• " + (n.appName ? n.appName + ": " : "") + (n.summary.length > 40 ? n.summary.substr(0, 39) + "…" : n.summary))
    return (Notifs.dnd ? "Do not disturb is on\n" : "") + latest.join("\n")
  }
  tipHint: "click  history  ·  right-click  do not disturb"

  onClicked: Notifs.panelOpen = !Notifs.panelOpen
  onRightClicked: Notifs.toggleDnd()
}
