// KeyLayout.qml — the keyboard layout in the bar: us / az. SUPER + Space or a
// click switches it. (The OSD on a switch: LayoutWatch.qml.)

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Module {
  id: root

  property string full: ""

  text: "us"
  reserve: "us"
  color: Theme.blueB
  hoverColor: Theme.textBody
  tipIcon: "\u{f030c}"
  tipTitle: full || "Keyboard"
  onClicked: Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])

  Process {
    id: read
    running: true
    command: ["bash", "-c", "hyprctl devices -j | jq -r '.keyboards[] | select(.main) | (.layout | split(\",\"))[.active_layout_index], .active_keymap'"]
    stdout: StdioCollector {
      onStreamFinished: {
        const l = text.trim().split("\n")
        if (l.length === 2) { root.text = l[0].trim(); root.full = l[1] }
      }
    }
  }
  Timer { id: soon; interval: 30; onTriggered: if (read.running) restart(); else read.running = true }
  Connections {
    target: Hyprland
    function onRawEvent(event) { if (event.name === "activelayout" || event.name === "configreloaded") soon.restart() }
  }
}
