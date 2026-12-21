//@ pragma IconTheme Gruvbox-Plus-Dark
// shell.qml — quickshell's entry point: the bar (one per screen), the OSD,
// notification popups and panel, the menus and the settings panel.
//
// Started by Hyprland (autostart.lua); restart: ~/.config/hypr/scripts/bar.sh
//
// IPC (qs ipc call …):
//   bar refresh                     a toggle changed: recheck them
//   osd popup "<icon>  <text>" <n>  show the OSD (n = 0-100, -1 for no bar)
//   notifs dnd / toggleDnd / setDnd <true|false> / panel / clear / dismiss
//   menu toggle <apps|clipboard|templates|emoji|keybinds> / close
//   bar refresh / toggle
//   caffeine state / toggle / set <true|false>
//   settings toggle / unfold <wifi|bluetooth|output>
//   lock lock / preview             the lock screen (Lock.qml)

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
  Variants {
    model: Quickshell.screens
    Bar {}
  }

  Popups {}

  BatteryWatch {}

  LayoutWatch {}                    // the OSD shows the keyboard layout on a switch

  LazyLoader {
    active: Notifs.panelOpen
    Panel {}
  }

  LazyLoader {
    active: Menus.open
    Menu {}
  }

  LazyLoader {
    active: Settings.open
    SettingsPanel {}
  }

  // the settings panel: toggle / unfold <wifi|bluetooth|output>
  IpcHandler {
    target: "settings"
    function toggle(): void { Settings.toggle() }
    function unfold(section: string): void { Settings.toggle(section) }
  }

  IpcHandler {
    target: "bar"
    function refresh(): void { Toggles.refresh() }
    function toggle(): void { Toggles.toggleBar() }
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
    function dismiss(): void { Notifs.dismissLatest() }
    function restore(): void { Notifs.restore() }
  }

  // caffeine from a keybind or a script
  IpcHandler {
    target: "caffeine"
    function state(): string { return Toggles.caffeine ? "true" : "false" }
    function toggle(): void { Toggles.toggleCaffeine() }
    function set(on: bool): void { Toggles.setCaffeine(on) }
  }

  // the lock screen (Lock.qml): lock / preview / locked
  IpcHandler {
    target: "lock"
    function lock(): void { Lock.lock() }
    function preview(): void { Lock.preview(!Lock.previewing) }
    function locked(): string { return Lock.locked ? "true" : "false" }
    // Create Lock right away, not on first use: after a reload while locked,
    // it has to be there to pick the lock back up.
    Component.onCompleted: Lock.locked
  }

  // apps / clipboard / templates / emoji / keybinds (see Menus.qml)
  IpcHandler {
    target: "menu"
    function toggle(mode: string): void { Menus.toggle(mode) }
    function close(): void { Menus.close() }
  }
}
