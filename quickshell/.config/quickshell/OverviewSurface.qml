// OverviewSurface.qml — the overview's window, over the whole screen but the bar: the
// workspace you look at large, the ones above and below it small, every window with its
// picture. It zooms out from what's on the screen, and into the window you choose.
//
//   ← → ↑ ↓ (or Ctrl or SUPER + H L K J)   along the columns; in a stack; the workspace above / below
//   Ctrl or SUPER + U / I, the wheel       the workspace above / below
//   SUPER + 1 … 5, SUPER + `               that workspace
//   … with SHIFT                           take the window along
//   type                                   only the windows that fit
//   Tab                                    the window used before this one
//   Enter, click                           go there; Ctrl + Enter: bring it to where you were
//   Del, SUPER + Q, middle-click           close it
//   drag                                   to another workspace
//   Esc                                    clears what's typed, then closes; so does SUPER + Z
//
// While it's open the keys come here and not to Hyprland's binds (ShortcutInhibitor),
// except those with dont_inhibit in binds.lua. If quickshell dies, that ends with it.

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  required property Reveal reveal

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: fullscreen ? WlrLayer.Overlay : WlrLayer.Top      // under the bar
  WlrLayershell.namespace: "qs-overview"
  WlrLayershell.keyboardFocus: Overview.open && !leaving && !regrab ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"
  // on its way out the mouse goes through it: if it still had the pointer when it's gone,
  // Hyprland would focus whatever is under that
  Region { id: nowhere }
  mask: Overview.open && !leaving ? null : nowhere
  ShortcutInhibitor { window: win; enabled: Overview.open && !win.leaving }
  // When the window that has Hyprland's focus closes, Hyprland forgets that the keyboard
  // is here: the letters still come, but SUPER + Q goes to its own bind. It only listens
  // again after the overview has really let go, so wait for that (onActiveChanged below).
  property bool regrab: false
  Connections {
    target: Hyprland
    function onRawEvent(e) { if (e.name === "closewindow" && Overview.open && !win.leaving) { win.regrab = true; again.restart() } }
  }
  Timer { id: again; interval: 100; onTriggered: win.regrab = false }

  readonly property real p: reveal.progress
  readonly property bool settled: ready && Overview.open && !leaving && !reveal.moving && p === 1
  readonly property bool searching: plan.query.trim() !== ""

  readonly property alias model: plan
  OverviewModel {
    id: plan
    width: win.screen?.width ?? 1920
    height: win.screen?.height ?? 1080
    top: Toggles.bar && !win.fullscreen ? Theme.barHeight : 0
  }

  // ── coming in ─────────────────────────────────────────────────────────────
  // Nothing shows until the windows on the screen have their pictures: the first
  // frame looks like the screen itself. (Or a moment later, if one doesn't come.)
  property bool ready: false
  function check() {
    if (ready) return
    for (let i = 0; i < windows.count; i++) {
      const w = windows.itemAt(i)
      if (!w || w.onScreen && !w.ready) return
    }
    go()
  }
  function go() { if (ready) return; ready = true; reveal.arrived() }
  Timer { running: !win.ready; interval: 200; onTriggered: win.go() }
  Component.onCompleted: { plan.start(); Cols.ask() }
  Component.onDestruction: Overview.gone()

  // ── what the keys and the mouse do ────────────────────────────────────────
  // Going somewhere: first the overview lets go of the keyboard (when it does, Hyprland
  // gives the focus back to the window that had it), then Hyprland goes there behind the
  // picture, and then the overview zooms into where the window is now.
  property bool leaving: false
  function lua(code) { Quickshell.execDetached(["hyprctl", "eval", code]) }
  function target(name) { return name === "scratch" ? "SCRATCH" : /^\d+$/.test(name) ? '"' + name + '"' : JSON.stringify("name:" + name) }
  function choose(address, bring) {
    if (leaving || !Overview.open) return
    if (address !== "") { if (searching) plan.at = address; else plan.select(address) }
    else if (searching) return
    const ws = bring ? plan.home : plan.byAddress[address]?.workspace.name ?? plan.ws
    leaving = true
    jump.command = ["hyprctl", "eval", "overview_go(" + target(ws) + ", " + (address !== "" ? '"' + address + '"' : "nil") + ", " + (bring ? "true" : "false") + ")"]
    if (!keys.Window.active) jump.running = true; else slow.start()
  }
  Connections {
    target: keys.Window.window
    function onActiveChanged() {
      if (keys.Window.active) return
      if (win.leaving) jump.running = true
      else if (win.regrab) win.regrab = false
      else if (!Overview.open) Overview.gone()
    }
  }
  Timer { id: slow; interval: 100; onTriggered: jump.running = true }
  Process { id: jump; onStarted: slow.stop(); onExited: { late.start(); arriving.enabled = true; Cols.ask() } }
  Connections { id: arriving; target: Cols; enabled: false; function onWindowsChanged() { Overview.open = false } }
  Timer { id: late; interval: 150; onTriggered: Overview.open = false }

  function shut(address) { if (address !== "") lua('hl.dispatch(hl.dsp.window.close({ window = "address:' + address + '" }))') }
  function send(address, name) {
    if (address === "" || !name || plan.byAddress[address]?.workspace.name === name) return
    lua('hl.dispatch(hl.dsp.window.move({ workspace = ' + target(name) + ', window = "address:' + address + '", follow = false }))')
  }
  function toRow(d, along) {
    if (!along) { plan.lookBy(d); return }
    const i = plan.row + d
    send(plan.at, plan.rows[i]?.name ?? "")
  }

  FocusScope {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onPressed: e => {
      const k = e.key, ctrl = (e.modifiers & Qt.ControlModifier) !== 0, meta = (e.modifiers & Qt.MetaModifier) !== 0
      const shift = (e.modifiers & Qt.ShiftModifier) !== 0, mod = ctrl || meta
      e.accepted = true
      if (win.leaving) return
      const code = e.nativeScanCode - 9          // 1 … 5 whatever Shift makes of them
      if (k === Qt.Key_Escape) { if (plan.query !== "") plan.query = ""; else Overview.open = false }
      else if (meta && k === Qt.Key_Z) { if (!e.isAutoRepeat) Overview.open = false }
      else if (k === Qt.Key_Return || k === Qt.Key_Enter) win.choose(plan.at, ctrl)
      else if (k === Qt.Key_Delete || meta && k === Qt.Key_Q) { if (!e.isAutoRepeat) win.shut(plan.at) }
      else if (k === Qt.Key_Tab) plan.cycle(1)
      else if (k === Qt.Key_Backtab) plan.cycle(-1)
      else if (k === Qt.Key_Left || mod && k === Qt.Key_H) plan.step(-1, 0)
      else if (k === Qt.Key_Right || mod && k === Qt.Key_L) plan.step(1, 0)
      else if (k === Qt.Key_Up || mod && k === Qt.Key_K) shift ? win.toRow(-1, true) : plan.step(0, -1)
      else if (k === Qt.Key_Down || mod && k === Qt.Key_J) shift ? win.toRow(1, true) : plan.step(0, 1)
      else if (k === Qt.Key_Backspace) plan.query = ctrl ? "" : plan.query.slice(0, -1)
      else if (win.searching && ctrl && k === Qt.Key_U) plan.query = ""
      else if (mod && k === Qt.Key_U) win.toRow(-1, shift)
      else if (mod && k === Qt.Key_I) win.toRow(1, shift)
      else if (meta && code >= 1 && code <= plan.numbered) shift ? win.send(plan.at, String(code)) : plan.look(String(code))
      else if (meta && (k === Qt.Key_QuoteLeft || k === Qt.Key_AsciiTilde)) shift ? win.send(plan.at, "scratch") : plan.look("scratch")
      else if (meta && k === Qt.Key_D) Overview.instead(() => Menus.toggle("all"))
      else if (meta && k === Qt.Key_S) Overview.instead(() => Settings.toggle())
      else if (!mod && e.text !== "" && e.text.charCodeAt(0) >= 32) { if (e.text !== " " || plan.query !== "") plan.query += e.text }
      else e.accepted = false
    }
  }

  // ── the picture of it all ─────────────────────────────────────────────────
  Item {
    id: content
    anchors.fill: parent
    opacity: win.ready ? 1 : 0

    // the wallpaper; out of focus and dark once it's open. Each drawn once and kept.
    Rectangle { anchors.fill: parent; color: Theme.bg0 }
    Image {
      id: wall
      anchors.fill: parent
      source: Lock.wallpaperUrl          // already in memory (Lock.qml)
      sourceSize: Lock.wallpaperSize
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
    }
    Item {
      anchors.fill: parent
      opacity: win.p
      layer.enabled: true
      MultiEffect {
        anchors.fill: parent
        source: wall
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 32
        blur: 1
      }
      Rectangle { anchors.fill: parent; color: Theme.bg0h; opacity: 0.6 }
    }

    // a click beside the windows: back. The wheel: the workspaces
    MouseArea {
      anchors.fill: parent
      enabled: win.settled
      onClicked: e => {
        const i = plan.rowAt(e.y)
        if (!win.searching && i !== plan.row) plan.look(plan.rows[i].name); else Overview.open = false
      }
      property real acc: 0
      onWheel: w => {
        if (win.searching) return
        const side = Math.abs(w.angleDelta.x) > Math.abs(w.angleDelta.y) || (w.modifiers & Qt.ShiftModifier)
        acc += Math.abs(w.angleDelta.x) > Math.abs(w.angleDelta.y) ? w.angleDelta.x : w.angleDelta.y
        while (Math.abs(acc) >= 120) {
          const d = acc > 0 ? -1 : 1
          acc += d * 120
          if (side) plan.step(d, 0); else plan.lookBy(d)
        }
      }
    }

    // the workspaces: a number each; an empty one is an outline
    Repeater {
      model: ScriptModel { values: plan.rows.map(r => r.name) }
      Item {
        id: line
        required property string modelData
        required property int index
        readonly property bool here: index === plan.row
        readonly property bool bare: (plan.rows[index]?.columns.length ?? 0) === 0
        readonly property real k: here ? plan.big : plan.small
        property real mid: plan.rowMiddle(index)
        property real size: k
        Behavior on mid { enabled: win.settled; Anim { kind: "enter" } }
        Behavior on size { enabled: win.settled; Anim { kind: "enter" } }
        opacity: win.searching ? 0 : win.p
        visible: opacity > 0
        Behavior on opacity { enabled: win.settled; Anim {} }

        Rectangle {
          visible: line.bare
          width: Math.round(plan.width * line.size)
          height: Math.round((plan.height - plan.top) * line.size)
          x: Math.round((plan.width - width) / 2)
          y: Math.round(line.mid - height / 2)
          color: Theme.alpha(Theme.bg0, 0.4)
          border.width: Theme.line
          border.color: line.here ? Theme.accent : Theme.bg2
          MouseArea { anchors.fill: parent; enabled: win.settled; onClicked: { plan.look(line.modelData); win.choose("", false) } }
        }
        Label {
          x: 48
          // the large one's is in the line under it, or a window would be behind it
          y: Math.round(line.here ? line.mid + plan.rowBig / 2 + (plan.between - height) / 2 : line.mid - height / 2)
          text: line.modelData === "scratch" ? "scratch" : line.modelData
          color: line.here ? Theme.textHi : Theme.textMid
          font.pixelSize: line.modelData === "scratch" ? Theme.textLg : Theme.display
          renderType: Text.CurveRendering
        }
      }
    }

    Repeater {
      id: windows
      // by address: the same picture stays while windows come, go and move
      model: ScriptModel { values: plan.addresses }
      OverviewWindow {
        id: one
        required property string modelData
        address: modelData
        overview: plan
        progress: win.p
        settled: win.settled
        onReadyChanged: win.check()
        Component.onCompleted: win.check()
        onChosen: win.choose(address, false)
        onClosing: win.shut(address)
        onDropped: y => { if (!win.searching) win.send(address, plan.rows[plan.rowAt(y)]?.name ?? "") }

        // what it is, while searching: the letters that fit in yellow
        Label {
          visible: win.searching && one.place.on
          y: parent.height + Theme.sp.md
          width: parent.width
          opacity: win.p
          textFormat: Text.StyledText
          text: { const l = plan.label(one.address); return win.marked(l.name + (l.title !== "" ? ", " + l.title : "")) }
          color: one.selected ? Theme.textHi : Theme.textMid
          font.pixelSize: Theme.textLg
        }
      }
    }

    // the selected window's name, under it
    Label {
      visible: opacity > 0
      opacity: win.searching ? 0 : win.p
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.round(plan.middle + plan.rowBig / 2 + (plan.between - height) / 2)
      width: Math.min(implicitWidth, plan.width * plan.big)
      text: { const l = plan.label(plan.at); return plan.at === "" ? "empty" : l.name + (l.title !== "" ? ", " + l.title : "") }
      color: plan.at === "" ? Theme.textLow : Theme.textHi
      font.pixelSize: Theme.textLg
    }

    // what's typed
    Row {
      visible: plan.query !== ""
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.round(plan.top + (plan.height - plan.top) * 0.125 - height / 2)
      opacity: win.p
      spacing: Theme.sp.xs
      Label { text: plan.query; color: Theme.textHi; font.pixelSize: 64; renderType: Text.CurveRendering; textFormat: Text.PlainText }
      Rectangle { width: 3; height: 56; anchors.verticalCenter: parent.verticalCenter; color: Theme.accent }
    }
    Label {
      visible: win.searching && plan.found.length === 0
      anchors.centerIn: parent
      text: "No window like that"
      color: Theme.textLow
      font.pixelSize: Theme.textLg
    }
    Row {
      visible: win.searching && plan.found.length > 0
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.round(plan.height - 0.07 * plan.height)
      opacity: win.p
      spacing: Theme.sp.xl
      Repeater {
        model: [["Enter", "go there"], ["Ctrl + Enter", "bring it here"], ["Del", "close"], ["Esc", "back"]]
        Row {
          required property var modelData
          spacing: Theme.sp.sm
          Label { text: parent.modelData[0]; color: Theme.textHi; font.pixelSize: Theme.fontSize }
          Label { text: parent.modelData[1]; color: Theme.textLow; font.pixelSize: Theme.fontSize }
        }
      }
    }
  }

  // the first place each word typed is in, in yellow (StyledText)
  function marked(s) {
    const low = s.toLowerCase(), hit = new Array(s.length).fill(false)
    for (const p of plan.query.trim().toLowerCase().split(/\s+/)) {
      const i = p === "" ? -1 : low.indexOf(p)
      for (let j = i; i >= 0 && j < i + p.length; j++) hit[j] = true
    }
    let out = "", on = false
    for (let i = 0; i < s.length; i++) {
      if (hit[i] !== on) { out += on ? "</font>" : '<font color="' + Theme.yellowB + '">'; on = hit[i] }
      out += s[i] === "&" ? "&amp;" : s[i] === "<" ? "&lt;" : s[i] === ">" ? "&gt;" : s[i]
    }
    return out + (on ? "</font>" : "")
  }
}
