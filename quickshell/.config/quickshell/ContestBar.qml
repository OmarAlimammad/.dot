// ContestBar.qml — next to the bar's clock during a contest: what's left of it.
// Takes no room otherwise. Nothing to click: it ends when it ends.

import QtQuick

Item {
  id: root

  Reveal { id: reveal; open: Contest.active }
  visible: reveal.alive
  opacity: reveal.progress
  transform: Translate { x: -Theme.rise * (1 - reveal.progress) }
  implicitWidth: reveal.alive ? module.implicitWidth : 0
  implicitHeight: module.implicitHeight

  Module {
    id: module
    text: Contest.shown
    color: Theme.bright(Theme.hue.contest)
    hoverColor: Theme.textBody
    tipIcon: "\u{f0538}"
    tipHue: Theme.bright(Theme.hue.contest)
    tipTitle: "Contest"
    tipLines: ["ends at " + Qt.formatTime(new Date(Contest.end), "HH:mm")]
    tipRows: Contest.sites.map(s => [s, "open"])
  }
}
