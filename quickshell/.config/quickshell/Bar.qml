// Bar.qml — the top bar:
//   left:   the Arch logo (the system panel) | workspaces (Spotify is in the settings panel)
//   center: clock
//   right:  the recording (while there is one), notifications bell, volume | battery | the gear at the edge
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
  // SUPER + B: the content slides off the top first, then the window goes
  // (and the windows below take its space).
  Reveal { id: reveal; open: Toggles.bar }
  visible: reveal.alive
  // The overlay layer, above the menus (top layer): they slide in from the
  // top of the screen behind the bar.
  WlrLayershell.layer: WlrLayer.Overlay

  // The overlay layer is drawn over fullscreen windows too: while one is
  // fullscreen here (not just maximized), draw nothing and let clicks
  // through. The window itself stays, so its space doesn't come and go and
  // the windows behind don't resize.
  readonly property bool fullscreen: Fullscreen.on(modelData.name)
  mask: fullscreen ? nothing : null
  Region { id: nothing }

  // the tooltip card, shared by all the modules
  TipLayer { bar: bar }

  // No background: the modules sit straight on the wallpaper.

  Item {
    id: content
    visible: !bar.fullscreen
    width: parent.width
    height: Theme.barContent
    y: -height * (1 - reveal.progress)
    opacity: reveal.progress

    Row {
      anchors.left: parent.left
      height: parent.height
      Logo {}
      Separator {}
      Workspaces {}
    }

    Clock {
      anchors.horizontalCenter: parent.horizontalCenter
    }

    Row {
      anchors.right: parent.right
      height: parent.height
      Recorder {}
      Inbox {}
      Volume {}
      Separator {}
      Battery {}
      Separator {}
      Controls {}
    }
  }
}
