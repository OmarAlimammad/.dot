//@ pragma IconTheme Gruvbox-Plus-Dark
// shell.qml — quickshell's entry point: the bar (one per screen), the OSD,
// notification popups and the notification panel.
//
// Start / stop:  ~/.config/hypr/scripts/bar.sh quickshell | waybar
//
// IPC (qs ipc call …):
//   bar refresh                     a toggle changed: recheck them
//   osd popup "<icon>  <text>" <n>  show the OSD (n = 0-100, -1 for no bar)
//   notifs dnd / toggleDnd / setDnd <true|false> / panel / clear

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
  Variants {
    model: Quickshell.screens
    Bar {}
  }

  Popups {}

  LazyLoader {
    active: Notifs.panelOpen
    Panel {}
  }

  IpcHandler {
    target: "bar"
    function refresh(): void { Toggles.refresh() }
  }

  IpcHandler {
    target: "osd"
    function popup(text: string, value: int): void { Osd.show(text, value) }
  }

  IpcHandler {
    target: "notifs"
    function dnd(): string { return Notifs.dnd ? "true" : "false" }
    function toggleDnd(): void { Notifs.toggleDnd() }
    function setDnd(on: bool): void { Notifs.setDnd(on) }
    function panel(): void { Notifs.panelOpen = !Notifs.panelOpen }
    function clear(): void { Notifs.clearAll() }
  }
}
