pragma Singleton
// Notifs.qml — the notification daemon.
//
// Every notification goes to the history (the panel, Panel.qml) and, unless
// do-not-disturb is on, pops up too (Popups.qml). Critical ones pop up even in
// do-not-disturb. Popups leave after their timeout (low 3 s, normal 5 s,
// critical: stay); they stay in the history until dismissed there.
// "Transient" notifications skip the history.
//
// The history is kept on disk too (the newest 50), so it's still there after a
// restart; what comes back from there are SavedNotif.qml objects.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
  id: root

  PersistentProperties {
    id: persist
    reloadableId: "notifs"
    property string session: ""         // this run of quickshell
    onLoaded: {
      if (session === "") session = String(Date.now())
      root.readSaved()
    }
  }
  readonly property bool dnd: Toggles.dnd      // kept there until the next login

  property bool panelOpen: false
  onPanelOpenChanged: if (panelOpen) popups = []   // they're all in the panel

  // Shown as popups now, newest first
  property var popups: []

  // Everything kept, newest first
  readonly property var history: [...server.trackedNotifications.values].reverse().concat(saved)
    .sort((a, b) => when(b) - when(a))

  // When each one arrived or last changed (Notification has no timestamp), by id
  property var times: ({})
  function when(n) { return n.saved ? n.when : times[n.id] ?? 0 }

  // ── by app ────────────────────────────────────────────────────────────────
  // [{ app, items }], the app with the newest one first
  readonly property var groups: {
    const out = []
    for (const n of history) {
      const g = out.find(g => g.app === n.appName)
      if (g) g.items.push(n)
      else out.push({ app: n.appName, items: [n] })
    }
    return out
  }
  function of(app) { return groups.find(g => g.app === app)?.items ?? [] }
  function clearApp(app) { for (const n of [...of(app)]) n.dismiss() }

  // ── on disk ───────────────────────────────────────────────────────────────
  // The ones of this run are still in the server after a reload: from the file
  // they only get their times back.
  property var saved: []                // SavedNotif, from earlier runs
  property bool ready: false            // the file has been read: safe to write
  Component { id: savedNotif; SavedNotif {} }
  FileView {
    id: file
    path: Quickshell.statePath("notifications.json")
    blockLoading: true
    printErrors: false
  }
  function readSaved() {
    if (ready) return
    let all = []
    try { all = JSON.parse(file.text()) } catch (e) {}
    if (!Array.isArray(all)) all = []
    const t = Object.assign({}, times), l = []
    for (const e of all) {
      if (e.session === persist.session) t[e.number] = e.when
      else l.push(savedNotif.createObject(root, e))
    }
    times = t
    saved = l
    ready = true
  }
  function dropSaved(n) {
    if (!saved.includes(n)) return
    saved = saved.filter(x => x !== n)
    popups = popups.filter(p => p !== n)
    n.destroy(2000)                     // its card is still on the way out
  }
  onHistoryChanged: writeLater.restart()
  Timer {
    id: writeLater
    interval: 500
    onTriggered: {
      if (!root.ready) { restart(); return }
      file.setText(JSON.stringify(root.history.filter(n => !n.transient).slice(0, 50).map(n => ({
        session: n.saved ? n.session : persist.session, number: n.saved ? n.number : n.id,
        when: root.when(n), appName: n.appName, appIcon: n.appIcon, desktopEntry: n.desktopEntry,
        summary: n.summary, body: n.body, urgency: n.urgency,
      }))))
    }
  }

  function setDnd(on) {
    Toggles.keepDnd(on)
    if (on) popups = popups.filter(n => n.urgency === NotificationUrgency.Critical)
    Osd.show(on ? "\u{f009b}  do not disturb" : "\u{f009a}  notifications on", -1)
  }
  function toggleDnd() { setDnd(!dnd) }

  // Do not disturb goes on with a contest and off again after it (unless it
  // was on already). Meant to stay: its owner asked for it not to be taken out, also when they ask.
  readonly property bool contesting: Chrono.contesting
  onContestingChanged: {
    if (contesting) {
      if (!dnd) { Toggles.keepContestDnd(true); setDnd(true) }
      Osd.show("\u{f0538}  contest until " + Qt.formatTime(new Date(Chrono.contestEnd), "HH:mm"), -1)
    } else {
      if (Toggles.contestDnd) { Toggles.keepContestDnd(false); setDnd(false) }
      tellContest("The contest is over", "Everything is open again.")
    }
  }
  function tellContest(title, text) { Quickshell.execDetached(["notify-send", "-a", "Contest", "--", title, text]) }

  function hidePopup(n) {
    popups = popups.filter(p => p !== n)
    if (n.transient && n.tracked) n.expire()
  }

  // SUPER + N: the newest popup goes away for good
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
    for (const n of [...history]) n.dismiss()
    popups = []
  }

  // Popup timeout in ms: the app's own, else by urgency (0 = stays)
  function timeout(n) {
    if (n.urgency === NotificationUrgency.Critical) return 0
    if (n.expireTimeout > 0) return n.expireTimeout          // already ms
    return n.urgency === NotificationUrgency.Low ? 3000 : 5000
  }

  function ago(n, now) {
    const t = n ? when(n) : 0
    if (!t) return ""
    const m = Math.floor((now - t) / 60000)
    if (m < 1) return "now"
    if (m < 60) return m + "m"
    const h = Math.floor(m / 60)
    if (h < 24) return h + "h"
    return Math.floor(h / 24) + "d"
  }

  // It's new, or the app changed it (same id): on top, unless it's quiet
  function raise(n) {
    times = Object.assign({}, times, { [n.id]: Date.now() })
    const rest = popups.filter(p => p !== n)
    popups = !panelOpen && (!dnd || n.urgency === NotificationUrgency.Critical) ? [n, ...rest] : rest
  }
  // Quickshell only announces new ones; a change shows in its texts. One with a
  // progress bar changes all the time: it doesn't come back once it's hidden.
  function changed(n) {
    if (n.hints.value !== undefined || popups.includes(n)) times = Object.assign({}, times, { [n.id]: Date.now() })
    else raise(n)
  }
  Instantiator {
    model: server.trackedNotifications
    delegate: Connections {
      required property var modelData
      target: modelData
      function onSummaryChanged() { root.changed(modelData) }
      function onBodyChanged() { root.changed(modelData) }
      function onClosed() { root.popups = root.popups.filter(p => p !== modelData) }
    }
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
      root.raise(n)
    }
  }
}
