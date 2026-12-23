pragma Singleton
// Record.qml — the screen recorder. SHIFT + PRINT: pick what to record
// the way you pick a screenshot (Shot.qml, ShotOverlay.qml); the same keys
// again stop it.
//
//   while picking   S = with the computer's sound, M = with the microphone
//                   (remembered)
//   while it runs   a red dot and the time in the bar (Recorder.qml): click =
//                   stop, right-click = pause; a red frame around a region
//                   (RecordFrame.qml), just outside what's recorded. The
//                   screen doesn't dim, lock or sleep by itself (Toggles.qml).
//   afterwards      ~/Videos/Recordings/<date>.mp4, copied as a file, and the
//                   preview card (ShotPreview.qml)
//
// `qs ipc call record toggle / stop / pause / state`. The work is done by
// scripts/record.sh, outside of quickshell: a reload finds a running
// recording again.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property string script: Quickshell.shellPath("scripts/record.sh")

  property bool running: false
  property bool paused: false
  property bool starting: false
  property bool stopping: false
  property var info: null               // { monitor, x, y, w, h, whole, sound }, logical

  // the time: what was recorded before the last pause, and since when it goes
  property real before: 0
  property real since: 0
  property real now: 0
  readonly property int seconds: Math.max(0, Math.floor((before + (since > 0 ? now - since : 0)) / 1000))
  readonly property string time: clock(seconds)
  function clock(s) {
    const two = n => String(n).padStart(2, "0")
    const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
    return (h > 0 ? h + ":" + two(m) : m) + ":" + two(s % 60)
  }
  Timer {
    interval: 250
    repeat: true
    running: root.running && !root.paused
    onTriggered: root.now = Date.now()
  }

  // what to record besides the picture, kept across restarts
  readonly property bool sound: persist.sound
  readonly property bool mic: persist.mic
  function toggleSound() { persist.sound = !persist.sound }
  function toggleMic() { persist.mic = !persist.mic }
  FileView {
    path: Quickshell.statePath("record.json")
    blockLoading: true
    onAdapterUpdated: writeAdapter()
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
    JsonAdapter {
      id: persist
      property bool sound: true
      property bool mic: false
    }
  }

  function toggle() {
    if (running) stop()
    else if (Shot.picking && Shot.toRecord) Shot.cancel()
    else if (!starting) Shot.take(true)
  }

  // From the pick (Shot.finish): a rect on a monitor, in logical coordinates.
  function start(mon, x, y, w, h, whole) {
    if (running || starting) return
    starting = true
    const sound = persist.sound ? (persist.mic ? "both" : "desktop") : persist.mic ? "mic" : "none"
    const i = { monitor: mon.name, x: Math.round(x), y: Math.round(y),
                w: Math.round(w), h: Math.round(h), whole: whole, sound: sound }
    starter.command = [script, "start",
      whole ? mon.name : `${i.w}x${i.h}+${mon.x + i.x}+${mon.y + i.y}`, sound, JSON.stringify(i)]
    settle.restart()
  }
  // the overlay has to be off the screen first
  Timer { id: settle; interval: 150; onTriggered: starter.running = true }

  function stop() {
    if (!running || stopping) return
    stopping = true
    Quickshell.execDetached([script, "stop"])
  }
  function togglePause() {
    if (!running || stopping || pauser.running) return
    pauser.command = [script, "pause", paused ? "false" : "true"]
    pauser.running = true
  }

  function read(text) {
    let s
    try { s = JSON.parse(text) } catch (e) { return }
    if (s.running) {
      before = s.done
      since = s.since
      now = Date.now()
      paused = s.paused
      info = s.info
    }
    running = s.running
    if (running && !waiter.running) waiter.running = true
  }
  function complain(text) {
    if (text.trim() === "") return
    console.warn("record:", text.trim())
    Quickshell.execDetached(["notify-send", "-a", "Screen recorder", "Recording failed", text.trim()])
  }

  Process {
    id: starter
    stdout: StdioCollector { onStreamFinished: root.read(text) }
    stderr: StdioCollector { onStreamFinished: root.complain(text) }
    onExited: root.starting = false
  }
  Process {
    id: pauser
    stdout: StdioCollector { onStreamFinished: root.read(text) }
    stderr: StdioCollector { onStreamFinished: root.complain(text) }
  }
  // is one still going from before a reload?
  Process {
    running: true
    command: [root.script, "state"]
    stdout: StdioCollector { onStreamFinished: root.read(text) }
  }
  // sits there until the recorder has ended and written its file
  Process {
    id: waiter
    command: [root.script, "wait"]
    stdout: StdioCollector {
      onStreamFinished: {
        let r
        try { r = JSON.parse(text) } catch (e) { return }
        Shot.showVideo(r.file, r.thumb, r.w, r.h, root.clock(Math.round(r.seconds)))
      }
    }
    stderr: StdioCollector { onStreamFinished: root.complain(text) }
    onExited: {
      root.running = false
      root.paused = false
      root.stopping = false
      root.info = null
    }
  }
}
