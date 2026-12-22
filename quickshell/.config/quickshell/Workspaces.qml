// Workspaces.qml — the scratchpad (Arch logo) and workspaces 1 … 5, in one row.
// Empty = faint, has windows = fg4, active = the accent, urgent = red. The
// line under the active one glides to the next: its front edge leaves first
// and lands with a slight overshoot, its back edge catches up, so it
// stretches on the way. Hover one to see its windows.
// Clicks go through go() in helpers.lua (it fixes the scratchpad animation);
// the wheel steps 1 … 5 like SUPER + SHIFT + wheel (step_workspace).

import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
  id: root

  readonly property int maxWs: 5        // MAX_WS in helpers.lua
  readonly property int maxLines: 8     // windows listed in a tooltip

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

  implicitWidth: row.x + row.implicitWidth + Theme.pad
  implicitHeight: Theme.barContent

  Row {
    id: row
    x: Theme.sp.md
    height: parent.height

    Repeater {
      id: buttons
      // the same names again = nothing rebuilt
      model: ScriptModel { values: root.names }

      delegate: Module {
        id: button
        required property string modelData
        required property int index
        readonly property bool scratch: modelData === "scratch"
        readonly property var ws: root.find(modelData)
        readonly property bool here: Hyprland.focusedWorkspace?.name === modelData
        readonly property bool urgent: ws?.urgent ?? false
        readonly property var windows: ws?.toplevels?.values ?? []

        minWidth: Theme.sp.xl
        padLeft: Theme.sp.xs
        padRight: Theme.sp.xs
        icon: scratch ? "\u{f08c7}" : ""
        text: scratch ? "" : modelData
        color: urgent ? Theme.crit
             : here ? Theme.accent
             : windows.length > 0 ? Theme.textMid
             : Theme.bg3
        hoverColor: urgent ? Theme.crit : here ? Theme.accent : Theme.textBody
        active: urgent && !here           // its own red line

        tipIcon: scratch ? "\u{f08c7}" : "\u{f0570}"
        tipTitle: scratch ? "Scratchpad" : "Workspace " + modelData
        tipHue: urgent ? Theme.crit : Theme.accent
        tipLines: {
          if (windows.length === 0) return ["Empty"]
          const l = windows.slice(0, root.maxLines).map(w => w.title || w.lastIpcObject?.class || "window")
          if (windows.length > root.maxLines) l.push("+ " + (windows.length - root.maxLines) + " more")
          return l
        }

        onClicked: root.hypr(scratch ? 'go("name:scratch")' : "go(" + modelData + ")")
        onWheelUp: if (!scratch) root.hypr("step_workspace(-1)")
        onWheelDown: if (!scratch) root.hypr("step_workspace(1)")
      }
    }
  }

  Rectangle {
    id: underline
    readonly property Item target: {
      const i = root.names.indexOf(Hyprland.focusedWorkspace?.name ?? "")
      return i >= 0 && buttons.count > i ? buttons.itemAt(i) : null
    }
    // where its two edges should be
    readonly property point goal: target ? Qt.point(row.x + target.x, row.x + target.x + target.width)
                                         : Qt.point(-1, -1)
    property real from: 0
    property real to: 0
    property bool placed: false          // the first place comes at once
    Timer { running: true; interval: 100; onTriggered: underline.placed = true }

    onGoalChanged: {
      if (goal.x < 0) return
      if (!placed) { from = goal.x; to = goal.y; return }
      const right = goal.x > from
      run(right ? toAnim : fromAnim, right ? goal.y : goal.x, true)
      run(right ? fromAnim : toAnim, right ? goal.x : goal.y, false)
    }
    // from wherever the edge is now, so quick switches just redirect it
    function run(anim, goal, front) {
      anim.stop()
      anim.kind = front ? "pop" : "trail"
      anim.to = goal
      anim.start()
    }
    Anim { id: fromAnim; target: underline; property: "from" }
    Anim { id: toAnim; target: underline; property: "to" }

    x: from
    width: Math.max(0, to - from)
    y: root.height - height
    height: Theme.line
    color: Theme.accent
    opacity: target ? 1 : 0
    Behavior on opacity { Anim {} }
  }
}
