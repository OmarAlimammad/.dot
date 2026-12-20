pragma Singleton
// Notifs.qml — the notification daemon.
//
// Every notification goes to the history (the panel, Panel.qml) and, unless
// do-not-disturb is on, pops up too (Popups.qml). Critical ones pop up even in
// do-not-disturb. Popups leave after their timeout (low 3 s, normal 5 s,
// critical: stay); they stay in the history until dismissed there.
// "Transient" notifications skip the history.

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
  id: root

  // Do not disturb survives config reloads (not restarts).
  PersistentProperties {
    id: persist
    reloadableId: "notifs"
    property bool dnd: false
  }
  readonly property bool dnd: persist.dnd

  property bool panelOpen: false
  onPanelOpenChanged: if (panelOpen) popups = []   // they're all in the panel

  // Shown as popups now, newest first
  property list<Notification> popups: []

  // Everything kept, newest first
  readonly property list<Notification> history: [...server.trackedNotifications.values].reverse()

  // When each one arrived (Notification has no timestamp), by id
  property var times: ({})

  function setDnd(on) {
    persist.dnd = on
    if (on) popups = popups.filter(n => n.urgency === NotificationUrgency.Critical)
    Osd.show(on ? "\u{f009b}  do not disturb" : "\u{f009a}  notifications on", -1)
  }
  function toggleDnd() { setDnd(!persist.dnd) }

  function hidePopup(n) {
    popups = popups.filter(p => p !== n)
    if (n.transient && n.tracked) n.expire()
  }

  // SUPER + N: the newest popup goes away for good (makoctl dismiss did this)
  function dismissLatest() {
    const n = popups.length > 0 ? popups[0] : history[0]
    if (n) n.dismiss()
  }

  // SUPER + SHIFT + N: the newest notification pops up again
  function restore() {
    const n = history[0]
    if (n && !popups.includes(n)) popups = [n, ...popups]
  }

  function clearAll() {
    for (const n of [...server.trackedNotifications.values]) n.dismiss()
    popups = []
  }

  // Popup timeout in ms: the app's own, else by urgency (0 = stays)
  function timeout(n) {
    if (n.urgency === NotificationUrgency.Critical) return 0
    if (n.expireTimeout > 0) return n.expireTimeout          // already ms
    return n.urgency === NotificationUrgency.Low ? 3000 : 5000
  }

  function ago(n, now) {
    const t = n ? times[n.id] : 0
    if (!t) return ""
    const m = Math.floor((now - t) / 60000)
    if (m < 1) return "now"
    if (m < 60) return m + "m"
    const h = Math.floor(m / 60)
    if (h < 24) return h + "h"
    return Math.floor(h / 24) + "d"
  }

  NotificationServer {
    id: server
    keepOnReload: true
    persistenceSupported: true
    bodySupported: true
    bodyMarkupSupported: true
    bodyHyperlinksSupported: true
    bodyImagesSupported: false
    actionsSupported: true
    actionIconsSupported: false
    imageSupported: true
    inlineReplySupported: false

    onNotification: n => {
      // Something still sending mako-style OSD messages: show them in the OSD.
      if (n.appName === "osd") {
        Osd.show(n.summary, n.hints.value ?? -1)
        n.expire()
        return
      }

      n.tracked = true
      const t = Object.assign({}, root.times)
      t[n.id] = Date.now()
      root.times = t

      // A replacement (same id) moves back to the top.
      const rest = root.popups.filter(p => p !== n)
      if (!root.panelOpen && (!root.dnd || n.urgency === NotificationUrgency.Critical))
        root.popups = [n, ...rest]
      else
        root.popups = rest

      n.closed.connect(() => { root.popups = root.popups.filter(p => p !== n) })
    }
  }
}
