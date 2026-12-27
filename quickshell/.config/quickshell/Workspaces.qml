// Workspaces.qml — workspaces 1 … 5 as marks. (The scratchpad isn't one of
// them: SUPER + `, and no mark is lit while you're on it.)
// The wide aqua one is where you are; a light square has windows, a dark one
// is empty, a red one wants attention. The aqua mark glides to the next: its
// front edge leaves first and lands with a slight overshoot, its back edge
// catches up, so it stretches on the way. Hover one to see its windows.
// Clicks go through go() in helpers.lua (it fixes the scratchpad animation);
// the wheel steps 1 … 5 like SUPER + wheel (step_workspace).

import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
  id: root

  readonly property int maxWs: 5        // MAX_WS in helpers.lua
  readonly property int maxLines: 8     // windows listed in a tooltip

  // 1 … maxWs, plus any other numbered workspace that exists
  // (Hyprland's special workspaces have negative ids and stay hidden).
  readonly property var names: {
    const ids = new Set()
    for (let i = 1; i <= maxWs; i++) ids.add(i)
    for (const ws of Hyprland.workspaces.values)
      if (ws.id > 0 && ws.name !== "scratch") ids.add(ws.id)
    return [...ids].sort((a, b) => a - b).map(String)
  }

  function find(name) {
    for (const ws of Hyprland.workspaces.values)
      if (ws.name === name) return ws
    return null
  }

  function hypr(lua) { Quickshell.execDetached(["hyprctl", "eval", lua]) }

  readonly property int side: Theme.sp.sm           // a square
  readonly property int gap: Theme.sp.sm
  readonly property int wide: Theme.sp.xl           // where you are
  readonly property int step: side + gap
  readonly property int here: names.indexOf(Hyprland.focusedWorkspace?.name ?? "")
  // where a mark starts; the ones after the wide one make room for it
  function start(i) { return Theme.pad + i * step + (here >= 0 && i > here ? wide - side : 0) }

  implicitWidth: 2 * Theme.pad + names.length * step - gap + wide - side
  implicitHeight: Theme.barContent

  Repeater {
    // the same names again = nothing rebuilt
    model: ScriptModel { values: root.names }

    // the whole height of the bar and half of the gaps take the mouse
    delegate: Module {
      id: button
      required property string modelData
      required property int index
      readonly property var ws: root.find(modelData)
      readonly property bool here: index === root.here
      readonly property bool urgent: (ws?.urgent ?? false) && !here
      readonly property var windows: ws?.toplevels?.values ?? []

      x: root.start(index) - root.gap / 2
      width: root.gap + (here ? root.wide : root.side)
      Behavior on x { enabled: line.placed; Anim { kind: "enter" } }

      Rectangle {
        x: root.gap / 2
        anchors.verticalCenter: parent.verticalCenter
        width: root.side
        height: root.side
        color: button.urgent ? Theme.crit
             : button.hovered ? Theme.textBody
             : button.windows.length > 0 ? Theme.textLow
             : Theme.bg2
        Behavior on color { CAnim {} }
      }

      tipIcon: "\u{f0570}"
      tipTitle: "Workspace " + modelData
      tipHue: urgent ? Theme.crit : Theme.accent
      tipLines: {
        if (windows.length === 0) return ["Empty"]
        const l = windows.slice(0, root.maxLines).map(w => w.title || w.lastIpcObject?.class || "window")
        if (windows.length > root.maxLines) l.push("+ " + (windows.length - root.maxLines) + " more")
        return l
      }

      onClicked: root.hypr("go(" + modelData + ")")
      onWheelUp: root.hypr("step_workspace(-1)")
      onWheelDown: root.hypr("step_workspace(1)")
    }
  }

  Rectangle {
    id: line
    // where its two edges should be
    readonly property point goal: root.here >= 0 ? Qt.point(root.start(root.here), root.start(root.here) + root.wide)
                                                 : Qt.point(-1, -1)
    property real from: 0
    property real to: 0
    property bool placed: false          // the first place comes at once
    Timer { running: true; interval: 100; onTriggered: line.placed = true }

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
    Anim { id: fromAnim; target: line; property: "from" }
    Anim { id: toAnim; target: line; property: "to" }

    x: from
    width: Math.max(0, to - from)
    anchors.verticalCenter: parent.verticalCenter
    height: root.side
    color: Theme.accent
    opacity: root.here >= 0 ? 1 : 0
    Behavior on opacity { Anim {} }
  }
}
