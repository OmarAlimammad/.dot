pragma Singleton
// Tips.qml — which bar module the tooltip card (TipLayer.qml) is showing.
// The first one waits a moment. With the card up, the next module takes it
// over at once (the card glides there); it leaves shortly after the mouse
// does, and for a little while after that comes back without the wait.

import QtQuick
import Quickshell

Singleton {
  id: root

  property Item current: null          // the module the card is for (kept while it leaves)
  property bool open: false
  property Item pending: null
  property bool warm: false

  function enter(m) {
    if (!m.hasTip || Settings.open) return
    leave.stop()
    if (open) { current = m; return }
    pending = m
    wait.interval = warm ? 40 : Theme.tipDelay
    wait.restart()
  }
  function exit(m) {
    if (pending === m) { pending = null; wait.stop() }
    if (open && current === m) leave.restart()
  }
  // a click opens something: out of its way
  function dismiss() {
    wait.stop(); leave.stop()
    pending = null
    open = false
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

  // no tooltips over the settings panel (it shows all of it anyway)
  Connections {
    target: Settings
    function onOpenChanged() { if (Settings.open) root.dismiss() }
  }
}
