// Volume.qml — the default output's volume ("Muted" when muted, a Bluetooth
// mark on Bluetooth). Wheel = ±1%, up to 100%. Click opens pavucontrol,
// right-click blueman. Straight from PipeWire: no polling.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Module {
  id: root

  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property bool ready: sink?.ready ?? false
  readonly property int volume: ready ? Math.round(sink.audio.volume * 100) : 0
  readonly property bool muted: ready && sink.audio.muted
  readonly property bool bluetooth: ready && (sink.properties["device.api"] ?? "") === "bluez5"

  // Keep the sink's volume and mute state live.
  PwObjectTracker { objects: [root.sink] }

  text: muted ? "Muted" : volume + (bluetooth ? " \u{f00af}" : "")
  color: muted ? Theme.bg3 : Theme.yellow
  tip: sink?.description ?? ""

  function setVolume(v) {
    if (ready) sink.audio.volume = Math.max(0, Math.min(100, v)) / 100
  }

  onWheelUp: setVolume(volume + 1)
  onWheelDown: setVolume(volume - 1)
  onClicked: Quickshell.execDetached(["pavucontrol"])
  onRightClicked: Quickshell.execDetached(["blueman-manager"])
}
