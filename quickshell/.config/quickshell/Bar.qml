// Bar.qml — the top bar, laid out like waybar:
//   left:   scratchpad + workspaces, Spotify
//   center: clock
//   right:  notifications bell, controls drawer | network | volume | battery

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
      Spotify {}
    }

    Clock {
      anchors.horizontalCenter: parent.horizontalCenter
    }

    Row {
      anchors.right: parent.right
      height: parent.height
      Inbox {}
      Controls {}
      Separator {}
      Network {}
      Separator {}
      Volume {}
      Separator {}
      Battery {}
    }
  }
}
