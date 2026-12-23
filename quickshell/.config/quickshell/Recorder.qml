// Recorder.qml — in the bar only while the screen is being recorded
// (Record.qml), left of the bell: a red dot and the time. Click = stop,
// right-click = pause / go on (gray while paused).

import QtQuick

Row {
  id: root

  Reveal { id: reveal; open: Record.running }
  visible: reveal.alive
  opacity: reveal.progress
  transform: Translate { x: Theme.rise * (1 - reveal.progress) }

  Module {
    icon: Record.paused ? "\u{f03e4}" : "\u{f044a}"
    text: Record.time
    color: Record.paused || Record.stopping ? Theme.textMid : Theme.hue.record

    tipIcon: icon
    tipTitle: Record.stopping ? "Saving" : Record.paused ? "Recording paused" : "Recording"
    tipRows: {
      const i = Record.info
      if (!i) return []
      return [["Picture", i.whole ? i.monitor : i.w + " × " + i.h],
              ["Sound", { none: "none", desktop: "computer", mic: "microphone",
                          both: "computer + microphone" }[i.sound]],
              ["Click", "stop"], ["Right-click", Record.paused ? "go on" : "pause"]]
    }

    onClicked: Record.stop()
    onRightClicked: Record.togglePause()
  }
  Separator {}
}
