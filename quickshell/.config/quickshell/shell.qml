// shell.qml — quickshell's entry point: one bar per screen, and the OSD.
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

  // qs ipc call osd popup "<icon>  <text>" <0-100, or -1 for no bar>
  IpcHandler {
    target: "osd"
    function popup(text: string, value: int): void { Osd.show(text, value) }
  }
}
