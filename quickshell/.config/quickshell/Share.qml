pragma Singleton
// Share.qml — an app wants to share the screen: what it can have, and the
// answer. The picker itself is SharePicker.qml.
//
// The portal (xdg-desktop-portal-hyprland) runs scripts/share.sh, which leaves
// the question in a folder of its own (request.json, and a picture of every
// monitor) and calls `qs ipc call share ask <folder>`. The answer goes back
// through that folder:
//
//   [SELECTION]<flags>/screen:<monitor>
//   [SELECTION]<flags>/window:<the portal's number for it>
//   [SELECTION]<flags>/workspace-id:<the portal's number for it>
//   [SELECTION]<flags>/region:<monitor>@<x>,<y>,<w>,<h>     (logical pixels)
//
// or nothing at all: cancelled. The flag r = "remember": the app gets a token
// to share the same thing again later without asking.
//
// A region is picked on the frozen screen, like a screenshot (Shot.qml).

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
  id: root

  property string dir: ""             // the question being asked; "" = none
  property bool open: false           // the picker is up (not while a region is picked)
  property string tab: "screens"      // the one used last
  // On every time: browsers ask twice for one share (a preview, then the real
  // thing), and only this token spares you the second picker.
  property bool remember: true

  // { kind, title, sub, image, icon, answer, … }, see read()
  property var screens: []
  property var windows: []
  property var workspaces: []
  readonly property var tabs: [
    { id: "screens", label: "Screen", icon: "\u{f0379}", items: screens },
    { id: "windows", label: "Windows", icon: "\u{f05af}", items: windows },
    { id: "workspaces", label: "Workspaces", icon: "\u{f0570}", items: workspaces },
  ].filter(t => t.items.length > 0)
  readonly property var items: tabs.find(t => t.id === tab)?.items ?? []

  // (blockAllReads: or text() gives the last question again while the new one loads)
  FileView { id: file; blockLoading: true; blockAllReads: true; printErrors: false }
  // names and icons: read from the start, they take a moment
  readonly property var apps: DesktopEntries.applications.values

  // ── the question ──────────────────────────────────────────────────────────
  function ask(from) {
    if (dir === from) return "ok"
    let r
    file.path = from + "/request.json"
    try { r = JSON.parse(file.text()) } catch (e) {
      console.warn("share: bad request in", from, e)
      return "bad"
    }
    if (dir !== "") cancel()
    read(r, from)
    if (tabs.length === 0) return "bad"
    if (!tabs.some(t => t.id === tab)) tab = tabs[0].id
    remember = true
    dir = from
    show()
    return "ok"
  }
  function show() {
    Menus.close()
    Settings.open = false
    Notifs.panelOpen = false
    open = true
  }

  // "<bytes>:<name>:<rest>;" again and again, the name's length in bytes
  function records(text) {
    const bytes = unescape(encodeURIComponent(text))
    const out = []
    let i = 0
    while (i < bytes.length) {
      const colon = bytes.indexOf(":", i)
      const n = parseInt(bytes.slice(i, colon))
      if (colon < 0 || isNaN(n)) break
      const end = bytes.indexOf(";", colon + 1 + n)
      if (end < 0) break
      out.push({ name: decodeURIComponent(escape(bytes.substr(colon + 1, n))),
                 rest: bytes.slice(colon + 2 + n, end) })
      i = end + 1
    }
    return out
  }

  function appName(cls) {
    const e = DesktopEntries.heuristicLookup(cls)
    return e?.name || cls || "Window"
  }
  function appIcon(cls) {
    return Quickshell.iconPath(DesktopEntries.heuristicLookup(cls)?.icon || cls, "application-x-executable")
  }
  function place(name) { return name === "scratch" ? "Scratchpad" : "Workspace " + name }

  function read(r, from) {
    const several = r.monitors.length > 1

    const outs = records(r.outputs)
    screens = outs.map(o => {
      const m = r.monitors.find(m => m.name === o.name)
      return {
        kind: "screen", icon: "\u{f0379}",
        title: several ? o.name : "Entire screen",
        sub: m ? (several ? m.model + "  ·  " : "") + m.width + " × " + m.height : o.name,
        image: "file://" + from + "/" + o.name + ".ppm",
        answer: "screen:" + o.name,
      }
    })
    if (outs.length > 0) screens = screens.concat([{
      kind: "region", icon: "\u{f0a6c}", title: "Part of the screen",
      sub: "draw it, or click a window's place",
    }])

    // the one used last first; the portal's address is Hyprland's, in decimal
    const wins = []
    for (const w of r.windows.split("[HA>]")) {
      const m = w.match(/^(\d+)\[HC>\]([\s\S]*?)\[HT>\]([\s\S]*)\[HE>\](\d+)$/)
      if (!m) continue
      const address = Number(m[4]).toString(16)
      const c = r.clients.find(c => c.address === "0x" + address)
      wins.push({
        kind: "window", image: appIcon(m[2]), address: address,
        title: m[3] || appName(m[2]),
        sub: appName(m[2]) + (c ? "  ·  " + place(c.workspace.name).toLowerCase() : ""),
        recent: c?.focusHistoryID ?? 999,
        answer: "window:" + m[1],
      })
    }
    windows = wins.sort((a, b) => a.recent - b.recent)

    workspaces = records(r.workspaces).map(w => {
      const on = r.clients.filter(c => c.mapped && !c.hidden && c.workspace.name === w.name)
      const mon = r.monitors.find(m => m.id === on[0]?.monitor)
               ?? r.monitors.find(m => m.activeWorkspace.name === w.name) ?? r.monitors[0]
      const swap = mon.transform % 2 === 1
      return {
        kind: "workspace", icon: "\u{f0570}", title: place(w.name),
        sub: (on.length === 0 ? "empty" : on.length === 1 ? "1 window" : on.length + " windows")
           + (r.monitors.some(m => m.activeWorkspace.name === w.name) ? "  ·  on screen" : ""),
        // the monitor's logical size, and the windows on it, the lowest first
        w: (swap ? mon.height : mon.width) / mon.scale,
        h: (swap ? mon.width : mon.height) / mon.scale,
        on: on.sort((a, b) => a.floating - b.floating || b.focusHistoryID - a.focusHistoryID)
              .map(c => ({ address: c.address.slice(2), x: c.at[0] - mon.x, y: c.at[1] - mon.y,
                           w: c.size[0], h: c.size[1] })),
        answer: "workspace-id:" + w.rest,
      }
    })
  }

  // a window's live picture (ScreencopyView): what to capture, by its address
  function toplevel(address) {
    return Hyprland.toplevels.values.find(t => t.address === address)?.wayland ?? null
  }

  // ── the answer ────────────────────────────────────────────────────────────
  function send(text) {
    if (dir === "") return
    Quickshell.execDetached([Quickshell.shellPath("scripts/share.sh"), "answer", dir, text])
    dir = ""
    open = false
  }
  function choose(item) {
    if (!open || !item) return
    if (item.kind === "region") {
      if (Shot.pickToShare()) open = false
    } else {
      give(item.answer)
    }
  }
  function give(what) { send("[SELECTION]" + (remember ? "r" : "") + "/" + what) }
  function cancel() {
    send("")
    if (Shot.toShare) Shot.cancel()
  }
  // from Shot.qml: a rect on a monitor (logical), or no pick after all
  function region(monitor, x, y, w, h) {
    give("region:" + monitor + "@" + [x, y, w, h].map(Math.round).join(","))
  }
  function back() { if (dir !== "") show() }

  // share.sh is gone (the portal was stopped): nobody to answer to
  function drop(which) {
    if (dir !== which) return
    dir = ""
    open = false
    if (Shot.toShare) Shot.cancel()
  }
}
