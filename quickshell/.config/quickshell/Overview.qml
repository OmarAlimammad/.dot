pragma Singleton
// Overview.qml — every window of every workspace at once (SUPER + Z): open or
// not. What's in it and where: OverviewModel.qml; the window and the keys:
// OverviewSurface.qml; one picture: OverviewWindow.qml.

import QtQuick
import Quickshell

Singleton {
  id: root

  property bool open: false

  function toggle() { if (open) open = false; else show() }
  function show() {
    if (Lock.wanted) return
    Menus.close()
    Settings.open = false
    Notifs.panelOpen = false
    Cal.open = false
    Sys.open = false
    open = true
  }

  // Close it and open something else: only once it has let go of the keyboard, as that
  // ends the focus grab of a menu or a panel, which would close right away.
  property var next: null
  function instead(what) { next = what; open = false; late.restart() }
  function gone() { if (!next) return; const f = next; next = null; late.stop(); f() }
  Timer { id: late; interval: 150; onTriggered: root.gone() }

  // anything else that takes the screen sends it away
  Connections { target: Lock; function onWantedChanged() { if (Lock.wanted) root.open = false } }
  Connections { target: Menus; function onOpenChanged() { if (Menus.open) root.open = false } }
}
