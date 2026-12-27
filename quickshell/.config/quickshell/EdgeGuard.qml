// EdgeGuard.qml — keeps a click meant for the shell from switching columns.
// In the scrolling layout a slice of the neighbouring columns peeks in at the
// screen's left and right edges, right under the ends of the bar, and a
// click on a slice moves the tape. Two invisible strips over the slices take
// the click instead:
//
//   always              just the corners' gap between the bar and the windows
//                       (a click that misses the workspaces or the battery)
//   a panel is around   the whole edge, also while it slides in or out: the
//                       click only closes it (DropPanel.qml's focus grab)
//
// With no panel a click on a slice still goes to that column. The strips are
// there from the start, so the panels, which come later, are above them.

import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
  id: root

  property bool panel: false             // a panel is around
  // A moment longer than the panel: when its window goes, Hyprland focuses
  // whatever is under the pointer, as if clicked. That has to be the strip.
  property bool whole: false
  onPanelChanged: {
    if (panel) { linger.stop(); whole = true }
    else linger.restart()
  }
  Timer { id: linger; interval: 300; onTriggered: root.whole = false }

  Variants {
    model: Quickshell.screens
    Scope {
      id: here
      required property ShellScreen modelData

      Variants {
        model: [true, false]
        PanelWindow {
          id: strip
          required property bool modelData      // the left one?

          screen: here.modelData
          anchors { top: true; bottom: true; left: modelData; right: !modelData }
          // half of what a 95% column leaves free (layouts.lua), and the gaps
          implicitWidth: Math.round(here.modelData.width * 0.025) + Theme.sp.md
          color: "transparent"
          exclusionMode: ExclusionMode.Ignore
          WlrLayershell.layer: WlrLayer.Top
          WlrLayershell.namespace: "quickshell-edge"
          WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

          mask: Region {
            width: strip.width
            // the bar's height, then gaps_out and the window's border (look.lua)
            height: root.whole ? strip.height
                  : Toggles.bar ? Theme.barHeight + Theme.sp.sm + Theme.line : 0
          }

          // The new click area only counts from the window's next frame, and an
          // empty window draws none: this changes with it (too faint to see).
          Rectangle {
            anchors.fill: parent
            color: Theme.alpha(Theme.bg0, root.whole ? 0.01 : 0)
          }

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onWheel: w => w.accepted = true
          }
        }
      }
    }
  }
}
