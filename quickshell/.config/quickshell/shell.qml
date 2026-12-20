// shell.qml — quickshell's entry point: one bar per screen.
//
// Start / stop:  ~/.config/hypr/scripts/bar.sh quickshell | waybar
// Scripts tell the bar a toggle changed with:  qs ipc call bar refresh

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
  Variants {
    model: Quickshell.screens
    Bar {}
  }

  IpcHandler {
    target: "bar"
    function refresh(): void { Toggles.refresh() }
  }
}
