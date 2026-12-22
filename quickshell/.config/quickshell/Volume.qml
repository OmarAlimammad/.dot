// Volume.qml — the default output's volume ("Muted" when muted, a Bluetooth
// mark on Bluetooth). Wheel = ±1%, up to 100%.
// Click opens the settings panel, right-click mutes. Straight from PipeWire.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Module {
  id: root

  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNode source: Pipewire.defaultAudioSource
  readonly property bool ready: sink?.ready ?? false
  readonly property int volume: ready ? Math.round(sink.audio.volume * 100) : 0
  readonly property bool muted: ready && sink.audio.muted
  readonly property bool bluetooth: ready && (sink.properties["device.api"] ?? "") === "bluez5"
  readonly property bool micMuted: source?.ready && source.audio ? source.audio.muted : false

  // Keep the sink's and the mic's volume and mute state live.
  PwObjectTracker { objects: [root.sink, root.source] }

  text: !ready ? "–" : muted ? "Muted" : volume
  reserve: "00"
  mark: bluetooth && !muted ? "\u{f00af}" : ""
  dimmed: !ready
  color: muted ? Theme.textOff : Theme.hue.volume
  hoverColor: muted ? Theme.textMid : Theme.bright(Theme.hue.volume)

  tipIcon: muted ? "\u{f075f}"
         : bluetooth ? "\u{f02cb}"
         : volume >= 60 ? "\u{f057e}" : volume >= 25 ? "\u{f0580}" : "\u{f057f}"
  tipHue: muted ? Theme.textMid : Theme.bright(Theme.hue.volume)
  tipTitle: sink?.nickname || sink?.description || "Audio"
  tipMeter: muted ? 0 : volume / 100
  tipRows: [
    ["Volume", muted ? "muted" : volume + "%"],
    ["Output", bluetooth ? "Bluetooth" : (sink?.description ?? "—")],
    ["Microphone", micMuted ? "muted" : "on"],
  ]

  function setVolume(v) {
    if (ready) sink.audio.volume = Math.max(0, Math.min(100, v)) / 100
  }

  onWheelUp: setVolume(volume + 1)
  onWheelDown: setVolume(volume - 1)
  onClicked: Settings.toggle()
  onRightClicked: if (ready) sink.audio.muted = !sink.audio.muted
}
