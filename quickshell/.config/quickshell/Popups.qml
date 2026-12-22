// Popups.qml — notification popups in the top-right corner under the bar,
// newest on top. They slide in from the right, slide out to it, and the rest
// close the gap smoothly. Empty space around them doesn't catch clicks.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]

  anchors { top: true; right: true }
  margins { top: 4; right: 4 }          // Hyprland's gaps_out
  // Over a fullscreen window the bar is hidden but keeps its space (Bar.qml):
  // ignore that space and go up to the top, as when SUPER + B hides the bar.
  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  exclusionMode: fullscreen ? ExclusionMode.Ignore : ExclusionMode.Normal
  exclusiveZone: 0                      // sit under the bar, take no space
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.namespace: "quickshell-notifications"

  implicitWidth: 360 + 40               // room for the slide
  implicitHeight: Math.max(1, list.contentHeight)
  color: "transparent"
  visible: Notifs.popups.length > 0 || list.count > 0

  mask: Region { item: list.contentItem }

  ListView {
    id: list
    anchors.fill: parent
    interactive: false
    spacing: 4

    model: ScriptModel { values: [...Notifs.popups] }

    delegate: Item {
      id: slot
      required property var modelData
      width: 400
      height: card.implicitHeight

      NotifCard {
        id: card
        x: 40
        notif: slot.modelData
        popup: true
        onHide: Notifs.hidePopup(slot.modelData)
      }
    }

    add: Transition {
      ParallelAnimation {
        NumberAnimation { property: "x"; from: 60; to: 0; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180 }
      }
    }
    remove: Transition {
      ParallelAnimation {
        NumberAnimation { property: "x"; to: 60; duration: 180; easing.type: Easing.InCubic }
        NumberAnimation { property: "opacity"; to: 0; duration: 160 }
      }
    }
    displaced: Transition {
      NumberAnimation { property: "y"; duration: 200; easing.type: Easing.OutCubic }
    }
  }
}
