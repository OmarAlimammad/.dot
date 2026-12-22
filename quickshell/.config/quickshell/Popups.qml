// Popups.qml — notification popups in the top-right corner under the bar,
// newest on top. They slide in from the screen's edge and back out to it, and
// the rest close the gap. Empty space around them doesn't catch clicks. The
// window only grows while popups are up, so it isn't resized as they move.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]

  anchors { top: true; right: true }
  margins.top: Theme.gap
  // Over a fullscreen window the bar is hidden but keeps its space (Bar.qml):
  // ignore that space and go up to the top, as when SUPER + B hides the bar.
  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  exclusionMode: fullscreen ? ExclusionMode.Ignore : ExclusionMode.Normal
  exclusiveZone: 0                      // sit under the bar, take no space
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.namespace: "quickshell-notifications"

  readonly property int off: Theme.notifWidth + Theme.gap     // past the edge

  implicitWidth: off
  property real tallest: 1
  implicitHeight: tallest
  color: "transparent"
  visible: Notifs.popups.length > 0 || list.count > 0 || leaving.running
  onVisibleChanged: tallest = visible ? Math.max(1, list.contentHeight) : 1

  // a removed card isn't counted any more, but still on its way out
  Timer { id: leaving; interval: Theme.dur.exit + 50 }

  mask: Region { item: cards }
  // to the screen's edge: the gap there must not click the window behind
  MouseArea { id: cards; width: win.off; height: list.contentHeight; acceptedButtons: Qt.AllButtons }

  ListView {
    id: list
    width: Theme.notifWidth
    height: win.height
    interactive: false
    spacing: Theme.gap
    onContentHeightChanged: win.tallest = Math.max(win.tallest, contentHeight)
    onCountChanged: leaving.restart()

    model: ScriptModel { values: [...Notifs.popups] }

    delegate: NotifCard {
      id: slot
      required property var modelData
      notif: modelData
      popup: true
      onHide: Notifs.hidePopup(modelData)
    }

    add: Transition { Anim { property: "x"; from: win.off; to: 0; kind: "enter" } }
    remove: Transition { Anim { property: "x"; to: win.off; kind: "exit" } }
    move: Transition { Anim { properties: "x,y"; kind: "list" } }
    // x too: a card pushed down while it's still coming in finishes coming in
    displaced: Transition {
      Anim { property: "y"; kind: "list" }
      Anim { property: "x"; to: 0; kind: "list" }
    }
  }
}
