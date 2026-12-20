pragma Singleton
// Toggles.qml — what the controls drawer shows: caffeine, do not disturb, night
// light, grayscale and the workspace layout.
//
// The checks are the ones in hypr/scripts/controls.sh (sourced, so they live in
// one place), run in a single shell. They rerun when a toggle script calls
// `qs ipc call bar refresh`, when the bar starts, and every 30 s as a fallback.
// The layout needs no shell: it comes from Hyprland's own workspace data.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
  id: root

  property bool caffeine: false
  property bool dnd: false
  property bool night: false
  property bool grayscale: false

  readonly property string layout: {
    const l = Hyprland.focusedWorkspace?.lastIpcObject?.tiledLayout
    return typeof l === "string" && l !== "" ? l : "scrolling"
  }

  readonly property var on: {
    const l = []
    if (caffeine) l.push("caffeine")
    if (dnd) l.push("do not disturb")
    if (night) l.push("night light")
    if (grayscale) l.push("grayscale")
    return l
  }

  readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"

  function refresh() {
    Hyprland.refreshWorkspaces()
    if (check.running) again = true
    else check.running = true
  }

  // A refresh asked for while the check runs: run it once more afterwards.
  property bool again: false

  Process {
    id: check
    command: ["bash", "-c",
      'source "$0"; for f in caffeine_on dnd_on night_on grayscale_on; do "$f" && echo 1 || echo 0; done',
      root.scripts + "controls.sh"]
    stdout: StdioCollector {
      onStreamFinished: {
        const v = text.trim().split("\n")
        if (v.length === 4) {
          root.caffeine = v[0] === "1"
          root.dnd = v[1] === "1"
          root.night = v[2] === "1"
          root.grayscale = v[3] === "1"
        }
      }
    }
    onExited: if (root.again) { root.again = false; running = true }
  }

  Timer {
    interval: 30000
    repeat: true
    running: true
    onTriggered: root.refresh()
  }

  // The layout is per workspace: reread the workspace data on a switch and
  // when the config changes (toggle_layout() sets it through hl.config).
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "workspacev2" || event.name === "configreloaded")
        Hyprland.refreshWorkspaces()
    }
  }

  Component.onCompleted: refresh()
}
