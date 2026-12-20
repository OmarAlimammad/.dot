pragma Singleton
// Toggles.qml — what the controls drawer shows: caffeine, night light,
// grayscale and the workspace layout. (Do not disturb lives in Notifs.qml.)
//
// Caffeine is quickshell's own: while it is on, the bar holds a Wayland idle
// inhibitor (Bar.qml), and hypridle, which keeps running, simply waits: no
// dimming, lock or sleep. (Without quickshell, caffeine.sh stops hypridle.)
//
// Night light and grayscale are checked with the functions in
// hypr/scripts/controls.sh (sourced, so they live in one place), in one shell.
// The check reruns when a toggle script calls `qs ipc call bar refresh`, when
// the bar starts, and every 30 s as a fallback. The layout needs no shell: it
// comes from Hyprland's own workspace data.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
  id: root

  // Caffeine and the bar's shown / hidden survive reloads and restarts of
  // quickshell, kept in $XDG_RUNTIME_DIR: a new login starts fresh.
  FileView {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-toggles.json"
    blockLoading: true                // the values are there before the bar shows
    onAdapterUpdated: writeAdapter()
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
    JsonAdapter {
      id: persist
      property bool caffeine: false
      property bool bar: true         // SUPER + B hides / shows it
    }
  }
  readonly property bool bar: persist.bar
  function toggleBar() { persist.bar = !persist.bar }
  readonly property bool caffeine: persist.caffeine
  property bool night: false
  property bool grayscale: false

  function setCaffeine(on) {
    persist.caffeine = on
    Osd.show(on ? "\u{f0176}  caffeine on" : "\u{f0176}  caffeine off", -1)
  }
  function toggleCaffeine() { setCaffeine(!persist.caffeine) }

  // Night light and grayscale: their scripts (they show the OSD and call
  // `qs ipc call bar refresh`). The layout: Hyprland's toggle_layout().
  function toggleNight() { Quickshell.execDetached([scripts + "sunset.sh"]) }
  function toggleGrayscale() { Quickshell.execDetached([scripts + "grayscale.sh"]) }
  function toggleLayout() {
    Quickshell.execDetached(["hyprctl", "eval", "toggle_layout()"])
    layoutRefresh.restart()
  }
  Timer { id: layoutRefresh; interval: 150; onTriggered: root.refresh() }

  readonly property string layout: {
    const l = Hyprland.focusedWorkspace?.lastIpcObject?.tiledLayout
    return typeof l === "string" && l !== "" ? l : "scrolling"
  }

  readonly property var on: {
    const l = []
    if (caffeine) l.push("caffeine")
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
      'source "$0"; for f in night_on grayscale_on; do "$f" && echo 1 || echo 0; done',
      root.scripts + "controls.sh"]
    stdout: StdioCollector {
      onStreamFinished: {
        const v = text.trim().split("\n")
        if (v.length === 2) {
          root.night = v[0] === "1"
          root.grayscale = v[1] === "1"
        }
      }
    }
    onExited: if (root.again) { root.again = false; running = true }
  }

  // hypridle must run for the inhibitor to mean anything. If it isn't running
  // when quickshell starts, caffeine was on the old way (hypridle stopped, or
  // waybar mode): keep caffeine on, the new way, and start hypridle again.
  Process {
    id: idleCheck
    running: true
    command: ["pgrep", "-x", "hypridle"]
    onExited: code => {
      if (code === 0) return
      persist.caffeine = true
      Quickshell.execDetached(["hypridle"])
    }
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
