// Inbox.qml — the bell in the bar, left of the volume, and its separator.
// Shows how many notifications are waiting (gone when there are none,
// do-not-disturb or not: the gear turns yellow for that); crossed out and
// orange in do-not-disturb. Click = the history panel, right-click = do not
// disturb.

import QtQuick

Row {
  id: root

  readonly property int count: Notifs.history.length
  property int last: 1                  // what it says while it leaves
  onCountChanged: if (count > 0) last = count
  Component.onCompleted: if (count > 0) last = count

  Reveal { id: reveal; open: root.count > 0 }
  visible: reveal.alive
  opacity: reveal.progress
  transform: Translate { x: Theme.rise * (1 - reveal.progress) }

  Module {
    icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
    text: root.last
    color: Notifs.dnd ? Theme.bright(Theme.hue.dnd) : Theme.hue.notifs
    active: Notifs.panelOpen

    tipIcon: icon
    tipTitle: root.last === 1 ? "1 notification" : root.last + " notifications"
    tipLines: {
      const l = Notifs.history.slice(0, 3).map(n => (n.appName ? n.appName + ": " : "") + n.summary)
      return Notifs.dnd ? ["Do not disturb is on"].concat(l) : l
    }

    onClicked: Notifs.panelOpen = !Notifs.panelOpen
    onRightClicked: Notifs.toggleDnd()
  }
  Separator {}
}
