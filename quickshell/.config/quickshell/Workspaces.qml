// Workspaces.qml — the scratchpad (Arch logo) and workspaces 1 … 5, in one row.
// Empty = bg2, has windows = fg4, active = aqua with an underline, urgent = red.
// Clicks go through go() in helpers.lua (it fixes the scratchpad animation);
// the wheel steps 1 … 5 like SUPER + SHIFT + wheel (step_workspace).

import QtQuick
import Quickshell
import Quickshell.Hyprland

Row {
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

  // 4px margin + 8px padding before the scratchpad, as in waybar
  Item { width: 4 + Theme.pad; height: 1 }

  Repeater {
    model: root.names

    delegate: Item {
      id: button
      required property string modelData
      readonly property bool scratch: modelData === "scratch"
      readonly property var ws: root.find(modelData)
      readonly property bool active: Hyprland.focusedWorkspace?.name === modelData
      readonly property bool urgent: ws?.urgent ?? false
      readonly property bool occupied: (ws?.toplevels?.values?.length ?? 0) > 0

      width: Math.max(24, label.implicitWidth + 8)
      height: Theme.barHeight - Theme.border

      Text {
        id: label
        anchors.centerIn: parent
        text: button.scratch ? "\u{f08c7}" : button.modelData
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.bold: true
        renderType: Text.NativeRendering
        color: mouse.containsMouse ? Theme.fg1
             : button.urgent ? Theme.redB
             : button.active ? Theme.aquaB
             : button.occupied ? Theme.fg4
             : Theme.bg2
        Behavior on color { ColorAnimation { duration: 150 } }
      }

      // underline
      Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 2
        color: button.urgent ? Theme.red : Theme.aqua
        opacity: button.urgent || button.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
      }

      MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.hypr(button.scratch ? 'go("name:scratch")' : "go(" + button.modelData + ")")

        // The scratchpad doesn't scroll, the numbers do.
        property real acc: 0
        onWheel: w => {
          if (button.scratch) return
          acc += w.angleDelta.y
          while (acc >= 120) { acc -= 120; root.hypr("step_workspace(-1)") }
          while (acc <= -120) { acc += 120; root.hypr("step_workspace(1)") }
        }
      }
    }
  }

  // 8px padding + 60px margin before the Spotify controls
  Item { width: Theme.pad + 60; height: 1 }
}
