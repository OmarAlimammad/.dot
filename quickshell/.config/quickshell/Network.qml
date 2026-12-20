// Network.qml — Wi-Fi / ethernet / disconnected icon. The card has the
// network, signal, address and traffic. Click opens the settings panel with
// the networks unfolded. Data from
// scripts/net.sh (iwd: quickshell's Networking module needs NetworkManager).

import QtQuick
import Quickshell
import Quickshell.Io

Module {
  id: root

  property var net: ({ type: "disconnected" })

  function bits(bytesPerSec) {
    let v = bytesPerSec * 8
    const units = ["b/s", "kb/s", "Mb/s", "Gb/s"]
    let i = 0
    while (v >= 1000 && i < units.length - 1) { v /= 1000; i++ }
    return (i === 0 ? v.toFixed(0) : v.toFixed(1)) + " " + units[i]
  }

  // Material Design icons, like the rest of the bar (one size); the signal
  // strength is in the card
  minWidth: 34
  text: net.type === "ethernet" ? "\u{f0200}" : net.type === "wifi" ? "\u{f05a9}" : "\u{f05aa}"
  color: net.type === "disconnected" ? Theme.redB : Theme.green

  tipIcon: text
  tipAccent: net.type === "disconnected" ? Theme.redB : Theme.greenB
  tipTitle: net.type === "wifi" ? (net.essid || "Wi-Fi")
          : net.type === "ethernet" ? "Ethernet" : "Disconnected"
  tipMeter: net.type === "wifi" ? (net.signal ?? 0) / 100 : -1
  tipRows: net.type === "disconnected" ? [] : [
    net.type === "wifi" ? ["Signal", net.signal + "%"] : ["Interface", net.ifname],
    ["Address", net.ip || "—"],
    ["Gateway", net.gw || "—"],
    ["Down", bits(net.down)],
    ["Up", bits(net.up)],
  ]
  tip: net.type === "disconnected" ? "No network" : ""

  onClicked: Settings.toggle("wifi")

  Process {
    id: proc
    running: true
    command: [Quickshell.shellPath("scripts/net.sh")]
    stdout: SplitParser {
      onRead: line => {
        try { root.net = JSON.parse(line) } catch (e) {}
      }
    }
    // Restart it if it ever dies.
    onExited: restart.start()
  }

  Timer {
    id: restart
    interval: 3000
    onTriggered: proc.running = true
  }
}
