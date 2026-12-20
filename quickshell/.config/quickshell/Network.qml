// Network.qml — wifi / ethernet / disconnected icon; the tooltip has the network,
// address and traffic. Click opens iwctl. Data from scripts/net.sh.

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
    return (i === 0 ? v.toFixed(0) : v.toFixed(1)) + units[i]
  }

  text: net.type === "wifi" ? "\u{f1eb}" : net.type === "ethernet" ? "\u{f0200}" : "\u{f05aa}"
  color: net.type === "disconnected" ? Theme.redB : Theme.green
  tip: net.type === "wifi"
         ? `${net.essid} (${net.signal}%)\n${net.ip}\n${bits(net.down)} ${bits(net.up)}`
     : net.type === "ethernet"
         ? `${net.ifname}\n${net.ip}\n${bits(net.down)} ${bits(net.up)}`
     : "Disconnected"

  onClicked: Quickshell.execDetached(["ghostty", "--class=rice.floating", "-e", "iwctl"])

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
