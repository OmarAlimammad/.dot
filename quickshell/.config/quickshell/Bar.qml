// Bar.qml — the top bar, laid out like waybar:
//   left:   scratchpad + workspaces (Spotify is in the settings panel)
//   center: clock
//   right:  notifications bell, volume | battery | the gear at the edge
//           (all but the bell open the settings panel; Wi-Fi is in there)

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: bar

  required property ShellScreen modelData
  screen: modelData

  anchors { top: true; left: true; right: true }
  implicitHeight: Theme.barHeight
  color: "transparent"

  WlrLayershell.namespace: "quickshell"
  visible: Toggles.bar                // SUPER + B
  WlrLayershell.layer: WlrLayer.Top

  // Caffeine: while it's on, hypridle waits (no dimming, lock or sleep).
  IdleInhibitor {
    window: bar
    enabled: Toggles.caffeine
  }

  Rectangle {
    anchors.fill: parent
    color: Theme.barBg

    Rectangle {
      anchors.bottom: parent.bottom
      width: parent.width
      height: Theme.border
      color: Theme.bg1
    }
  }

  Item {
    id: content
    anchors { top: parent.top; left: parent.left; right: parent.right }
    height: Theme.barHeight - Theme.border

    Row {
      anchors.left: parent.left
      height: parent.height
      Workspaces {}
    }

    Clock {
      anchors.horizontalCenter: parent.horizontalCenter
    }

    Row {
      anchors.right: parent.right
      height: parent.height
      Inbox { id: inbox }
      Separator { visible: inbox.visible }
      Volume {}
      Separator {}
      Battery {}
      Separator {}
      Controls {}
    }
  }
}
