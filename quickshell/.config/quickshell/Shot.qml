pragma Singleton
// Shot.qml — screenshots (hyprshot's job before).
//
//   PRINT          freeze the screen, then pick (ShotOverlay.qml):
//                    drag = a region, click a window = that window,
//                    click the desktop = the whole monitor
//   SHIFT + PRINT  the same pick, to record it (Record.qml)
//   screen sharing the same pick, for "part of the screen" (Share.qml)
//
// `qs ipc call shot take` (binds.lua). scripts/shot.sh grabs every monitor
// first (grim, raw PPM in /run), so what you pick from is a still picture:
// menus and tooltips stay put. The crop comes from that picture (ffmpeg), goes
// to the clipboard and to ~/Pictures/Screenshots, and a preview card shows it
// (ShotPreview.qml). The rest happens there:
//
//   the pencil  draw on it (ShotEditor.qml): copied, and saved as a second
//               file, <name>-edited
//   the bin     clipboard only: every file of this shot goes, the picture stays
//               on the clipboard (wl-copy has its own copy). A recording moves
//               out of the way instead (record.sh clip)

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property string script: Quickshell.shellPath("scripts/shot.sh")

  property bool busy: false           // from the keypress until the picture is there
  property bool toRecord: false       // no shot: the pick gets recorded
  property bool toShare: false        // no shot: the pick goes to the app that asked (Share.qml)
  property bool picking: false        // the overlay is up
  property string dir: ""             // this shot's frozen pictures, <dir>/<monitor>.ppm
  property var monitors: []           // hyprctl monitors, at the moment of the freeze
  property var windows: []            // visible windows, topmost first (see collect)

  // the last shot, for the preview card
  property bool previewing: false
  property string file: ""
  property int shotW: 0
  property int shotH: 0
  property var files: []              // everything saved of it: the shot, then what was drawn on it
  property bool video: false          // it's a recording
  property string thumb: ""          // the picture on the card: the shot, or a video's first frame
  property string length: ""         // a video's
  property string shotMonitor: ""     // where it was taken, and that monitor's scale
  property real shotScale: 1
  property int serial: 0              // bumps on every shot: restarts the card's timer

  // the editor
  property bool editing: false
  property string editFile: ""        // the picture being drawn on
  readonly property string drawnFile: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-shot-drawn.ppm"
  // remembered from one shot to the next
  property string tool: "arrow"
  property int ink: 0
  property int inkSize: 1

  // `after`: something of ours is on its way out (the settings panel), wait for it
  function take(record, after) {
    if (busy || editing) return
    toRecord = record
    busy = true
    dir = Quickshell.env("XDG_RUNTIME_DIR") + "/qs-shot/" + Date.now()
    // The preview card mustn't end up in the shot: hide it, give the
    // compositor a moment to take it off, then freeze.
    if (previewing || after) { previewing = false; later.restart() }
    else freeze.running = true
  }

  // for Share.qml: its picker is on its way out
  function pickToShare() {
    if (busy || editing) return false
    toShare = true
    take(false, true)
    return true
  }

  function cancel() {
    later.stop()
    picking = false
    busy = false
    if (toShare) { toShare = false; Share.back() }
  }

  Timer {
    id: later
    interval: Math.max(Theme.dur.exit, Theme.dur.panelExit) + 120   // the way out, and a frame or two
    onTriggered: freeze.running = true
  }

  // Physical size of a monitor (rotated ones swap).
  function physical(mon) {
    const swap = mon.transform % 2 === 1
    return { w: swap ? mon.height : mon.width, h: swap ? mon.width : mon.height }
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
    if (toShare) {
      if (x1 - x0 < 16 || y1 - y0 < 16) { cancel(); return }      // a slip of the hand
      busy = false
      toShare = false
      if (x1 - x0 === p.w && y1 - y0 === p.h) Share.give("screen:" + mon.name)
      else Share.region(mon.name, x0 / s, y0 / s, (x1 - x0) / s, (y1 - y0) / s)
      return
    }
    if (toRecord) {
      busy = false
      if (x1 - x0 < 16 || y1 - y0 < 16) return        // a slip of the hand
      // The encoder wants even sizes of 128 and up (it fills up with black
      // bars): a smaller pick grows, and stays on the screen.
      const fit = v => Math.max(128, Math.floor(v / 2) * 2)
      const w1 = fit(x1 - x0), h1 = fit(y1 - y0)
      Record.start(mon, Math.min(x0, p.w - w1) / s, Math.min(y0, p.h - h1) / s, w1 / s, h1 / s,
                   x1 - x0 === p.w && y1 - y0 === p.h)
      return
    }
    shotW = x1 - x0
    shotH = y1 - y0
    shotMonitor = mon.name
    shotScale = s
    save.command = [script, "save", dir + "/" + mon.name + ".ppm",
                    String(x0), String(y0), String(shotW), String(shotH)]
    save.running = true
  }

  Process {
    id: freeze
    command: [root.script, "freeze", root.dir]
    stdout: StdioCollector {
      onStreamFinished: {
        if (!root.busy) return            // cancelled meanwhile
        let data
        try { data = JSON.parse(text) } catch (e) {
          console.warn("shot: freeze failed:", text)
          root.cancel()
          return
        }
        root.monitors = data.monitors
        root.windows = root.collect(data.monitors, data.clients)
        root.picking = true
      }
    }
  }

  Process {
    id: save
    stdout: StdioCollector {
      onStreamFinished: {
        const path = text.trim()
        root.busy = false
        if (path !== "") root.show(path, [path])
      }
    }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") console.warn("shot:", text.trim())
    }
  }

  function show(path, all) {
    file = path
    files = all
    thumb = path
    video = false
    serial++
    previewing = true
  }

  // A finished recording. Not in the middle of a shot, the editor, or another
  // card: those use the same properties.
  property var nextVideo: null
  function showVideo(path, picture, w, h, time) {
    nextVideo = { path: path, picture: picture, w: w, h: h, time: time }
    flush()
  }
  function flush() {
    const v = nextVideo
    if (!v || busy || editing || previewing) return
    nextVideo = null
    shotW = v.w
    shotH = v.h
    shotMonitor = ""
    file = v.path
    files = [v.path]
    thumb = v.picture
    length = v.time
    video = true
    serial++
    previewing = true
  }
  onBusyChanged: Qt.callLater(flush)
  onEditingChanged: Qt.callLater(flush)
  onPreviewingChanged: Qt.callLater(flush)

  // ── the editor ────────────────────────────────────────────────────────────
  // the preview card's pencil
  function annotate() {
    if (busy || editing || video) return
    previewing = false
    editFile = file
    editing = true
  }
  signal keepFailed()
  // left without saving: back to the card
  function closeEditor() {
    editing = false
    show(file, files)
  }
  // the editor wrote `drawnFile`: make it a PNG, copy it, show the card
  function keep() {
    keeper.command = [script, "keep", drawnFile, editFile]
    keeper.running = true
  }
  Process {
    id: keeper
    stdout: StdioCollector {
      onStreamFinished: {
        const path = text.trim()
        if (path === "") { root.keepFailed(); return }   // the drawing stays up
        root.editing = false
        root.show(path, root.files.concat([path]))
      }
    }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") console.warn("shot:", text.trim())
    }
  }

  function open() {
    // as the menu opens files: a video in Brave (xdg-open knows no app for those)
    Quickshell.execDetached([Quickshell.shellPath("scripts/files.sh"), "open", file])
    previewing = false
  }
  function remove() {
    Quickshell.execDetached(video ? [Record.script, "clip", file] : [script, "delete"].concat(files))
    Osd.show("\u{f014c}  only on the clipboard now", -1)
    previewing = false
  }
}
