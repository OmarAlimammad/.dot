// LayoutWatch.qml — the keyboard layout (us / az, SUPER + Space switches):
// when it changes, the OSD shows the new one. (In the bar: KeyLayout.qml.)
//
// Hyprland sends `activelayout>>keyboard,Layout name` when a keyboard switches.
// Several keyboards (keyd's and the real ones) can report the same switch,
// and a config reload can resend it, so only a real change shows. The
// starting layout comes from the main keyboard.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Item {
  id: root

  property string current: ""

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name !== "activelayout") return
      const d = event.data
      const name = d.slice(d.indexOf(",") + 1)
      if (name === "" || name === root.current) return
      const first = root.current === ""
      root.current = name
      if (!first) Osd.show("\u{f030c}  " + name, -1)
    }
  }

  Process {
    running: true
    command: ["bash", "-c", "hyprctl devices -j | jq -r '.keyboards[] | select(.main) | .active_keymap'"]
    stdout: StdioCollector {
      onStreamFinished: if (root.current === "") root.current = text.trim()
    }
  }
}
