// Bar.qml — the top bar:
//   left:   the workspaces, the window you're in
//   center: the clock; on its left the stopwatch, on its right the contest and the
//           timer, while they're in use
//   right:  "rec" while the screen is recorded, new notifications, the keyboard layout, volume, battery
//           (these two open the settings panel; Wi-Fi is in there)
//
// Text only, no icons, and only space between the items. A panel that opens changes nothing up here.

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
  // hidden (from the menu): the content slides off the top first, then the window goes
  // (and the windows below take its space).
  Reveal { id: reveal; open: Toggles.bar }
  visible: reveal.alive
  // The overlay layer, above the panels (top layer): they slide in from the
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

  Item {
    id: content
    visible: !bar.fullscreen
    width: parent.width
    height: Theme.barContent
    y: -height * (1 - reveal.progress)
    opacity: reveal.progress

    // the bar itself: solid, over the whole window (or none: the menu's "Bar background")
    Rectangle {
      width: parent.width
      height: Theme.barHeight
      color: Theme.bar
      opacity: Theme.barSolid ? 1 : 0
      Behavior on opacity { Anim {} }
    }

    Row {
      anchors.left: parent.left
      anchors.leftMargin: Theme.sp.sm
      height: parent.height
      spacing: Theme.sp.xs
      Workspaces {}
      Columns {}
    }

    // the clock stays in the middle, whatever is next to it
    ChronoBar { stopwatch: true; anchors { right: clock.left; rightMargin: Theme.sp.xs } }
    Clock {
      id: clock
      anchors.horizontalCenter: parent.horizontalCenter
    }
    ChronoBar { id: contest; contest: true; anchors { left: clock.right; leftMargin: width > 0 ? Theme.sp.xs : 0 } }
    ChronoBar { anchors { left: contest.right; leftMargin: Theme.sp.xs } }

    Row {
      anchors.right: parent.right
      height: parent.height
      spacing: Theme.sp.xs
      Recorder {}
      Inbox {}
      KeyLayout {}
      Volume {}
      Battery {}
    }
  }
}
