pragma Singleton
// Toggles.qml — the switches in the menu and the settings panel: caffeine, night light,
// grayscale and the workspace layout. (Do not disturb lives in Notifs.qml;
// only its on / off is kept here.)
//
// Caffeine is quickshell's own: while it is on, a tiny invisible window holds
// a Wayland idle inhibitor (below), and hypridle simply waits: no dimming,
// lock or sleep. Its own window, not the bar's: an inhibitor only counts
// while its window is shown, and the menu can hide the bar.
//
// Night light and grayscale are checked in one small shell: is hyprsunset
// running, is a screen shader set, and which level night light has.
// The check reruns when a toggle script calls `qs ipc call bar refresh`, when
// the bar starts, and every 30 s as a fallback. The layout needs no shell: it
// comes from Hyprland's own workspace data.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

Singleton {
  id: root

  // Caffeine, do not disturb and the bar's shown / hidden survive reloads and
  // restarts of quickshell, kept in $XDG_RUNTIME_DIR: a new login starts fresh.
  FileView {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-toggles.json"
    blockLoading: true                // the values are there before the bar shows
    onAdapterUpdated: writeAdapter()
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
    JsonAdapter {
      id: persist
      property bool caffeine: false
      property bool dnd: false        // Notifs.qml's
      property bool contestDnd: false // a contest turned it on, and turns it off again (Notifs.qml)
      property bool bar: true         // the menu hides / shows it
    }
  }
  readonly property bool bar: persist.bar
  function toggleBar() { persist.bar = !persist.bar }
  readonly property bool caffeine: persist.caffeine
  readonly property bool dnd: persist.dnd
  function keepDnd(on) { persist.dnd = on }
  readonly property bool contestDnd: persist.contestDnd
  function keepContestDnd(on) { persist.contestDnd = on }
  property bool night: false
  property int nightLevel: 3500      // K, the level picked last (sunset.sh keeps it)
  property bool grayscale: false

  function setCaffeine(on) {
    persist.caffeine = on
    Osd.show(on ? "\u{f0176}  caffeine on" : "\u{f0176}  caffeine off", -1)
  }
  function toggleCaffeine() { setCaffeine(!persist.caffeine) }

  // Night light and grayscale: their scripts (they show the OSD and call
  // `qs ipc call bar refresh`). The layout: Hyprland's toggle_layout().
  function toggleNight() { Quickshell.execDetached([scripts + "sunset.sh"]) }
  // The slider: 0 = 6000 K, barely warm … 1 = 2000 K. Turns it on if it's off.
  // One change at a time; while one runs only the latest waits, so dragging
  // never piles them up and the last one always goes.
  readonly property real nightWarmth: (6000 - nightLevel) / 4000
  property bool nightPending: false
  function setNightWarmth(v) {
    nightLevel = 6000 - Math.round(Math.max(0, Math.min(1, v)) * 40) * 100
    night = true
    nightPending = true
    if (!nightSet.running) sendNight()
  }
  function sendNight() {
    if (!nightPending) return
    nightPending = false
    nightSet.command = [scripts + "sunset.sh", "set", String(nightLevel)]
    nightSet.running = true
  }
  Process {
    id: nightSet
    onExited: root.sendNight()
  }

  function toggleGrayscale() { Quickshell.execDetached([scripts + "grayscale.sh"]) }
  function toggleLayout() {
    Quickshell.execDetached(["hyprctl", "eval", "toggle_layout()"])
    layoutRefresh.restart()
  }
  Timer { id: layoutRefresh; interval: 150; onTriggered: root.refresh() }

  // var, not string: on a hot reload the old instance's bindings give back
  // undefined while it's torn down, and a string property logged a warning
  // ("Unable to assign [undefined] to QString") on every reload.
  readonly property var layout: {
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
      'pgrep -x hyprsunset >/dev/null && echo 1 || echo 0; ' +
      's=$(hyprctl getoption decoration:screen_shader | awk \'/str:/ {print $2}\'); ' +
      '[ -n "$s" ] && [ "$s" != "[[EMPTY]]" ] && echo 1 || echo 0; ' +
      '"$1" level', "check", root.scripts + "sunset.sh"]
    stdout: StdioCollector {
      onStreamFinished: {
        const v = text.trim().split("\n")
        if (v.length === 3) {
          root.grayscale = v[1] === "1"
          if (nightSet.running || root.nightPending) return     // being changed right now
          root.night = v[0] === "1"
          root.nightLevel = parseInt(v[2])
        }
      }
    }
    onExited: if (root.again) { root.again = false; running = true }
  }

  LazyLoader {
    active: root.caffeine || Record.running     // a recording keeps the screen on too

    PanelWindow {
      id: holder
      screen: Quickshell.screens[0]
      anchors { top: true; left: true }
      implicitWidth: 1
      implicitHeight: 1
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Top   // the layer the bar's inhibitor worked from
      WlrLayershell.namespace: "quickshell-caffeine"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}                   // takes no clicks

      IdleInhibitor {
        window: holder
        enabled: settled.done
      }
      // Hyprland only counts an inhibitor whose window is already there, and
      // doesn't look again when it appears: so the window first.
      Timer {
        id: settled
        property bool done: false
        interval: 300
        running: true
        onTriggered: done = true
      }
    }
  }

  // The layout is per workspace: reread the workspace data on a switch and
  // when the config changes (toggle_layout() sets it through hl.config).
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "workspacev2") Hyprland.refreshWorkspaces()
      else if (event.name === "configreloaded") root.refresh()     // (it can reset the shader)
    }
  }

  Component.onCompleted: refresh()
}
