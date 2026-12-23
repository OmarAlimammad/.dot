pragma Singleton
// Shot.qml — screenshots (hyprshot's job before).
//
//   PRINT          freeze the screen, then pick (ShotOverlay.qml):
//                    drag = a region, click a window = that window,
//                    click the desktop = the whole monitor
//   SHIFT + PRINT  the focused window, at once
//   CTRL + PRINT   the focused monitor, at once
//   ALT + PRINT    like PRINT, but only to the clipboard (no file)
//   SUPER + PRINT  like PRINT, then draw on it (ShotEditor.qml) before it's
//                  copied and saved
//
// `qs ipc call shot take <region|window|screen|clip|edit>` (binds.lua).
// scripts/shot.sh grabs every monitor first (grim, raw PPM in /run), so what
// you pick from is a still picture: menus and tooltips stay put. The crop
// comes from that picture (ffmpeg), goes to the clipboard and to
// ~/Pictures/Screenshots, and a preview card shows it (ShotPreview.qml). The
// card's pencil opens the editor too; that saves a second file, <name>-edited,
// and the first one stays as it was.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property string script: Quickshell.shellPath("scripts/shot.sh")

  property string mode: ""            // region / window / screen, while a shot is on
  property bool clipOnly: false
  property bool picking: false        // the overlay is up
  property string dir: ""             // this shot's frozen pictures, <dir>/<monitor>.ppm
  property var monitors: []           // hyprctl monitors, at the moment of the freeze
  property var windows: []            // visible windows, topmost first (see collect)

  // the last shot, for the preview card
  property bool previewing: false
  property string file: ""
  property int shotW: 0
  property int shotH: 0
  property bool shotClip: false
  property string shotMonitor: ""     // where it was taken, and that monitor's scale
  property real shotScale: 1
  property int serial: 0              // bumps on every shot: restarts the card's timer

  // the editor
  property bool toEditor: false       // this shot goes there first
  property bool editing: false
  property string editFile: ""        // the picture being drawn on
  property string editFrom: ""        // the saved shot it is, or "" for a new one
  property bool editClip: false       // the result only goes to the clipboard
  readonly property string drawnFile: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-shot-drawn.ppm"
  // remembered from one shot to the next
  property string tool: "arrow"
  property int ink: 0
  property int inkSize: 1

  function take(m) {
    if (mode !== "" || editing) return
    clipOnly = m === "clip"
    toEditor = m === "edit"
    mode = m === "clip" || m === "edit" ? "region" : m
    dir = Quickshell.env("XDG_RUNTIME_DIR") + "/qs-shot/" + Date.now()
    // The preview card mustn't end up in the shot: hide it, give the
    // compositor a moment to take it off, then freeze.
    if (previewing) { previewing = false; later.restart() }
    else freeze.running = true
  }

  function cancel() {
    picking = false
    mode = ""
  }

  Timer {
    id: later
    interval: Theme.dur.exit + 120      // its way out, and a frame or two
    onTriggered: freeze.running = true
  }

  // Physical size of a monitor (rotated ones swap) and its logical size.
  function physical(mon) {
    const swap = mon.transform % 2 === 1
    return { w: swap ? mon.height : mon.width, h: swap ? mon.width : mon.height }
  }
  function logical(mon) {
    const p = physical(mon)
    return { w: p.w / mon.scale, h: p.h / mon.scale }
  }

  // Windows you can see, per monitor, in that monitor's logical coordinates.
  // Topmost first: an open special workspace, then floating windows, then the
  // most recently focused.
  function collect(monitors, clients) {
    const out = []
    for (const c of clients) {
      if (!c.mapped || c.hidden) continue
      const mon = monitors.find(m => m.id === c.monitor)
      if (!mon) continue
      const special = mon.specialWorkspace?.name !== "" && c.workspace?.name === mon.specialWorkspace?.name
      if (!special && !c.pinned && c.workspace?.name !== mon.activeWorkspace?.name) continue
      out.push({
        monitor: mon.name,
        x: c.at[0] - mon.x, y: c.at[1] - mon.y, w: c.size[0], h: c.size[1],
        label: c.class || c.initialClass || c.title || "window",
        rank: (special ? 0 : 4) + (c.floating ? 0 : 2),
        recent: c.focusHistoryID,
        focused: c.focusHistoryID === 0,
      })
    }
    return out.sort((a, b) => a.rank - b.rank || a.recent - b.recent)
  }

  // A rect in logical coordinates on one monitor → crop its frozen picture.
  function finish(monName, x, y, w, h) {
    picking = false
    const mon = monitors.find(m => m.name === monName)
    if (!mon) { cancel(); return }
    const p = physical(mon)
    const s = mon.scale
    const x0 = Math.max(0, Math.min(p.w, Math.round(x * s)))
    const y0 = Math.max(0, Math.min(p.h, Math.round(y * s)))
    const x1 = Math.max(0, Math.min(p.w, Math.round((x + w) * s)))
    const y1 = Math.max(0, Math.min(p.h, Math.round((y + h) * s)))
    if (x1 - x0 < 1 || y1 - y0 < 1) { cancel(); return }
    shotW = x1 - x0
    shotH = y1 - y0
    shotMonitor = mon.name
    shotScale = s
    save.command = [script, "save", dir + "/" + mon.name + ".ppm",
                    String(x0), String(y0), String(shotW), String(shotH),
                    toEditor ? "edit" : clipOnly ? "clip" : "file"]
    save.running = true
  }

  Process {
    id: freeze
    command: [root.script, "freeze", root.dir]
    stdout: StdioCollector {
      onStreamFinished: {
        let data
        try { data = JSON.parse(text) } catch (e) {
          console.warn("shot: freeze failed:", text)
          root.cancel()
          return
        }
        root.monitors = data.monitors
        root.windows = root.collect(data.monitors, data.clients)

        if (root.mode === "region") { root.picking = true; return }

        const focusedMon = data.monitors.find(m => m.focused) ?? data.monitors[0]
        const win = root.mode === "window" ? root.windows.find(w => w.focused) : null
        if (win) {
          root.finish(win.monitor, win.x, win.y, win.w, win.h)
        } else {
          const l = root.logical(focusedMon)
          root.finish(focusedMon.name, 0, 0, l.w, l.h)
        }
      }
    }
  }

  Process {
    id: save
    stdout: StdioCollector {
      onStreamFinished: {
        const path = text.trim()
        root.mode = ""
        if (path === "") return
        if (root.toEditor) root.edit(path, "", false)
        else root.show(path, root.clipOnly)
      }
    }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") console.warn("shot:", text.trim())
    }
  }

  function show(path, clip) {
    file = path
    shotClip = clip
    serial++
    previewing = true
  }

  // ── the editor ────────────────────────────────────────────────────────────
  function edit(path, from, clip) {
    editFile = path
    editFrom = from
    editClip = clip
    editing = true
  }
  // the preview card's pencil
  function annotate() {
    if (mode !== "" || editing) return
    previewing = false
    edit(file, shotClip ? "" : file, shotClip)
  }
  signal keepFailed()
  function closeEditor() { editing = false }
  // the editor wrote `drawnFile`: make it a PNG, copy it, show the card
  function keep() {
    keeper.command = [script, "keep", drawnFile, editClip ? "clip" : "file", editFrom]
    keeper.running = true
  }
  Process {
    id: keeper
    stdout: StdioCollector {
      onStreamFinished: {
        const path = text.trim()
        if (path === "") { root.keepFailed(); return }   // the drawing stays up
        root.editing = false
        root.show(path, root.editClip)
      }
    }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") console.warn("shot:", text.trim())
    }
  }

  function open() {
    Quickshell.execDetached(["xdg-open", file])
    previewing = false
  }
  function remove() {
    Quickshell.execDetached([script, "delete", file])
    previewing = false
  }
}
