// Logo.qml — the Arch logo at the bar's left edge: opens the system panel
// (SystemPanel.qml), the way the gear at the other end opens the settings.
// Hover = the main numbers, measured only while they're shown.

import QtQuick

Module {
  id: root

  icon: "\u{f08c7}"
  color: Theme.bright(Theme.hue.cpu)
  hoverColor: Theme.textBody
  active: Sys.open
  padLeft: Theme.pad + Theme.sp.sm       // reaches the screen's edge
  onClicked: Sys.toggle()

  readonly property bool looking: hovered || (Tips.open && Tips.current === root)
  onLookingChanged: Sys.peek = looking

  tipIcon: icon
  tipHue: color
  tipTitle: "System"
  tipRows: {
    const d = Sys.now, r = []
    r.push(["Processor", d ? Math.round(d.cpu) + "%" : "…"])
    r.push(["Memory", d ? Math.round(100 * d.mem.used / d.mem.total) + "%, " + Sys.size(d.mem.used) : "…"])
    if (!d || d.temp !== null) r.push(["Temperature", d ? d.temp + "°" : "…", d?.temp >= 85 ? Theme.warn : undefined])
    r.push(["Disk", d ? Sys.size(d.disk.free) + " free" : "…"])
    if (d?.gpu) r.push(["NVIDIA", d.gpu.awake ? "awake" : "asleep", d.gpu.awake ? Theme.warn : undefined])
    if (Sys.updates > 0) r.push(["Updates", String(Sys.updates)])
    return r
  }
}
