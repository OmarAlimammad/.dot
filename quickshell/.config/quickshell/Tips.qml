pragma Singleton
// Tips.qml — which bar module the tooltip card (TipLayer.qml) is showing.
// The first one waits a moment. With the card up, the next module takes it
// over at once (the card glides there); it leaves shortly after the mouse
// does, and for a little while after that comes back without the wait.
// A pinned card (the calendar, clicked open) stays until it's closed, and
// hovering other modules leaves it alone.

import QtQuick
import Quickshell

Singleton {
  id: root

  property Item current: null          // the module the card is for (kept while it leaves)
  property bool open: false
  property Item pending: null
  property bool warm: false
  property bool pinned: false
  property Item under: null            // the module the mouse is on

  // nothing stays up over a panel or a menu; when it closes, the module the
  // mouse is already on gets its turn
  readonly property bool blocked: Settings.open || Notifs.panelOpen || Menus.open || Share.open
  onBlockedChanged: if (blocked) dismiss(); else if (under) enter(under)

  function enter(m) {
    under = m
    if (pinned || blocked || !m.hasTip) return
    leave.stop()
    if (open) { current = m; return }
    pending = m
    wait.interval = warm ? 40 : Theme.tipDelay
    wait.restart()
  }
  function exit(m) {
    if (under === m) under = null
    if (pending === m) { pending = null; wait.stop() }
    if (open && !pinned && current === m) leave.restart()
  }
  function toggle(m) {
    if (pinned && current === m) { dismiss(); return }
    wait.stop(); leave.stop()
    pending = null
    current = m
    pinned = true
    open = true
  }
  // a click opens something: out of its way
  function dismiss() {
    wait.stop(); leave.stop()
    pending = null
    open = false
    pinned = false
  }

  onOpenChanged: if (open) { warm = true; cool.stop() } else cool.restart()

  Timer {
    id: wait
    onTriggered: {
      if (!root.pending) return
      root.current = root.pending
      root.pending = null
      root.open = true
    }
  }
  Timer { id: leave; interval: 100; onTriggered: root.open = false }
  Timer { id: cool; interval: 400; onTriggered: root.warm = false }

  Connections {
    target: Toggles
    function onBarChanged() { root.dismiss() }
  }
}
