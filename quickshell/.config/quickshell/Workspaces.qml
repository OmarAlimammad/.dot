// Workspaces.qml — the scratchpad (Arch logo) and workspaces 1 … 5, in one row.
// Empty = bg2, has windows = fg4, active = aqua, urgent = red. The aqua
// underline slides to the active workspace. Hover one to see its windows.
// Clicks go through go() in helpers.lua (it fixes the scratchpad animation);
// the wheel steps 1 … 5 like SUPER + SHIFT + wheel (step_workspace).

import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
  id: root

  readonly property int maxWs: 5   // MAX_WS in helpers.lua

  // "scratch", then 1 … maxWs, plus any other numbered workspace that exists
  // (Hyprland's special workspaces have negative ids and stay hidden).
  readonly property var names: {
    const ids = new Set()
    for (let i = 1; i <= maxWs; i++) ids.add(i)
    for (const ws of Hyprland.workspaces.values)
      if (ws.id > 0 && ws.name !== "scratch") ids.add(ws.id)
    return ["scratch"].concat([...ids].sort((a, b) => a - b).map(String))
  }

  function find(name) {
    for (const ws of Hyprland.workspaces.values)
      if (ws.name === name) return ws
    return null
  }

  function hypr(lua) { Quickshell.execDetached(["hyprctl", "eval", lua]) }

  // 4px margin + 8px padding before the scratchpad; 8px padding + 60px margin
  // before the Spotify controls (waybar's spacing)
  implicitWidth: row.implicitWidth + 4 + Theme.pad + Theme.pad + 60
  implicitHeight: Theme.barHeight - Theme.border

  Row {
    id: row
    x: 4 + Theme.pad
    height: parent.height

    Repeater {
      id: buttons
      model: root.names

      delegate: Module {
        id: button
        required property string modelData
        required property int index
        readonly property bool scratch: modelData === "scratch"
        readonly property var ws: root.find(modelData)
        readonly property bool active: Hyprland.focusedWorkspace?.name === modelData
        readonly property bool urgent: ws?.urgent ?? false
        readonly property var windows: ws?.toplevels?.values ?? []

        minWidth: 24
        padLeft: 4
        padRight: 4
        text: scratch ? "\u{f08c7}" : modelData
        color: hovered ? Theme.fg1
             : urgent ? Theme.redB
             : active ? Theme.aquaB
             : windows.length > 0 ? Theme.fg4
             : Theme.bg2

        tipIcon: scratch ? "\u{f08c7}" : "\u{f0570}"
        tipTitle: scratch ? "Scratchpad" : "Workspace " + modelData
        tipAccent: urgent ? Theme.redB : Theme.aquaB
        tip: windows.length === 0 ? "empty"
           : windows.map(w => {
               const t = w.title || w.lastIpcObject?.class || "window"
               return "• " + (t.length > 46 ? t.substr(0, 45) + "…" : t)
             }).join("\n")
        tipHint: scratch ? "click  open  ·  SUPER + `" : "click  go  ·  scroll  up / down"

        onClicked: root.hypr(scratch ? 'go("name:scratch")' : "go(" + modelData + ")")
        onWheelUp: if (!scratch) root.hypr("step_workspace(-1)")
        onWheelDown: if (!scratch) root.hypr("step_workspace(1)")

        // urgent: its own red underline
        Rectangle {
          anchors.bottom: parent.bottom
          width: parent.width
          height: 2
          color: Theme.red
          visible: button.urgent && !button.active
        }
      }
    }
  }

  // The aqua underline, sliding to the active workspace
  Rectangle {
    id: underline
    readonly property Item target: {
      const i = root.names.indexOf(Hyprland.focusedWorkspace?.name ?? "")
      return i >= 0 && buttons.count > i ? buttons.itemAt(i) : null
    }
    y: row.height - height
    height: 2
    x: target ? row.x + target.x : 0
    width: target ? target.width : 0
    opacity: target ? 1 : 0
    color: Theme.aqua
    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 150 } }
  }
}
