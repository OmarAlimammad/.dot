// Recorder.qml — "rec" in the bar while the screen is being recorded
// (Record.qml), left of the notifications: red, gray while paused. Click =
// stop, right-click = pause / go on, hover = how long and what.

import QtQuick

Item {
  id: root

  Reveal { id: reveal; open: Record.running }
  visible: reveal.alive
  opacity: reveal.progress

  // it makes its room as it comes
  implicitWidth: module.implicitWidth * reveal.progress
  implicitHeight: module.implicitHeight

  Module {
    id: module
    text: Record.stopping ? "saving" : "rec"
    color: Record.paused || Record.stopping ? Theme.textMid : Theme.crit

    tipIcon: Record.paused ? "\u{f03e4}" : "\u{f044a}"
    tipTitle: Record.stopping ? "Saving" : Record.paused ? "Recording paused" : "Recording"
    tipRows: {
      const i = Record.info
      if (!i) return []
      return [["Time", Record.time], ["Picture", i.whole ? i.monitor : i.w + " × " + i.h],
              ["Sound", { none: "none", desktop: "computer", mic: "microphone",
                          both: "computer + microphone" }[i.sound]],
              ["Click", "stop"], ["Right-click", Record.paused ? "go on" : "pause"]]
    }

    onClicked: Record.stop()
    onRightClicked: Record.togglePause()
  }
}
