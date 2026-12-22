pragma Singleton
// Fullscreen.qml — which monitors are showing a real fullscreen window
// (SUPER + SHIFT + F; Hyprland's mode 2). Maximized windows (SUPER + F, mode
// 1) don't count: the bar stays for those.
//
// The bar sits on the overlay layer (so the menus can slide in behind it),
// and Hyprland draws the overlay layer over fullscreen windows too: the bar
// hides itself while this says so, as Hyprland did for it on the top layer.
//
// Rechecked on the Hyprland events that can change it, a moment later so a
// burst of them runs hyprctl once.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
  id: root

  property var monitors: []           // names, e.g. ["eDP-1"]
  function on(name) { return monitors.includes(name) }

  readonly property var events: [
    "fullscreen", "workspacev2", "focusedmonv2", "openwindow", "closewindow",
    "movewindowv2", "moveworkspacev2", "monitoradded", "monitorremoved",
    "configreloaded",
  ]

  Connections {
    target: Hyprland
    function onRawEvent(event) { if (root.events.includes(event.name)) later.restart() }
  }

  Timer {
    id: later
    interval: 30
    onTriggered: if (check.running) restart(); else check.running = true
  }

  Process {
    id: check
    running: true
    command: ["bash", "-c", "jq -rn --argjson m \"$(hyprctl -j monitors)\" --argjson c \"$(hyprctl -j clients)\" "
      + "'$m[] | .activeWorkspace.id as $w | select(any($c[]; .workspace.id == $w and .fullscreen == 2)) | .name'"]
    stdout: StdioCollector {
      onStreamFinished: {
        const l = text.split("\n").filter(s => s !== "")
        if (JSON.stringify(l) !== JSON.stringify(root.monitors)) root.monitors = l
      }
    }
  }
}
