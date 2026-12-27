// Inbox.qml — "2 new" in the bar, left of the keyboard layout.
// Shows how many notifications are waiting (gone when there are none);
// orange in do-not-disturb. Click = the history panel,
// right-click = do not disturb.

import QtQuick

Item {
  id: root

  readonly property int count: Notifs.history.length
  property int last: 1                  // what it says while it leaves
  onCountChanged: if (count > 0) last = count
  Component.onCompleted: if (count > 0) last = count

  Reveal { id: reveal; open: root.count > 0 }
  visible: reveal.alive
  opacity: reveal.progress
  transform: Translate { x: Theme.rise * (1 - reveal.progress) }

  implicitWidth: module.implicitWidth
  implicitHeight: module.implicitHeight

  Module {
    id: module
    text: root.last + " new"
    color: Notifs.dnd ? Theme.bright(Theme.hue.dnd) : Theme.hue.notifs

    tipIcon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
    tipTitle: root.last === 1 ? "1 notification" : root.last + " notifications"
    tipLines: {
      const l = Notifs.history.slice(0, 3).map(n => (n.appName ? n.appName + ": " : "") + n.summary)
      return Notifs.dnd ? ["Do not disturb is on"].concat(l) : l
    }

    onClicked: Notifs.panelOpen = !Notifs.panelOpen
    onRightClicked: Notifs.toggleDnd()
  }
}
