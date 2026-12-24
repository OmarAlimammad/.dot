// SystemPanel.qml — how the computer is doing, dropping down in the top-left
// corner, under the Arch logo (state: Sys.qml):
//
//   󰣇 System, up since …                [ updates ]   click = install them
//   [ processor ] [ memory ]             the last minute; click = sort by it
//   [ temperature ] [ disk ]
//   the NVIDIA card: asleep, or what it's doing
//   the busiest apps                     × closes one
//
// The apps keep their places while the mouse or the keyboard is on them, so
// nothing moves away under a click.
//
// Keyboard: ↑ ↓ (j k, Tab) move, ← → (h l) between processor and memory, Enter
// clicks what has the outline; on an app Enter or Del asks to close it, Enter
// again does. Esc steps back, then closes.

import QtQuick
import Quickshell

DropPanel {
  id: panel

  name: "system"
  left: true
  cardWidth: 400
  cardHeight: col.implicitHeight + 2 * Theme.sp.lg
  animateHeight: true
  onDismissed: Sys.open = false

  readonly property var now: Sys.now

  // ── the apps shown: the biggest ones, by `sort` ───────────────────────────
  property string sort: "cpu"            // or "mem"
  readonly property int rows: 7
  property var shown: []                 // their ids
  property string asking: ""             // the one waiting for "close it?"
  readonly property bool held: listHover.hovered || asking !== "" || nav.startsWith("app")
  onHeldChanged: if (!held) arrange()
  onSortChanged: arrange(true)
  Connections {
    target: Sys
    function onByIdChanged() { panel.arrange() }
    function onOpenChanged() { if (Sys.open) { panel.nav = ""; panel.asking = ""; keys.forceActiveFocus() } }
  }
  Component.onCompleted: arrange(true)
  function arrange(anew) {
    const by = Sys.byId
    // processor: smoothed and in steps of half a percent, then by memory, or
    // the idle ones would swap places all the time
    const rank = a => sort === "mem" ? 0 : Math.round(a.calm * 2)
    const all = Object.keys(by).sort((a, b) => rank(by[b]) - rank(by[a]) || by[b].mem - by[a].mem)
    const stay = held && !anew ? shown.filter(id => by[id]) : []
    shown = stay.concat(all.filter(id => !stay.includes(id))).slice(0, rows)
    if (asking !== "" && !by[asking]) asking = ""
  }
  readonly property real biggest: Math.max(...shown.map(id => Sys.byId[id]?.[sort] ?? 0), 1)

  // ── keyboard ──────────────────────────────────────────────────────────────
  property string nav: ""                // "" (not used yet), updates, cpu, mem, htop, app<n>
  readonly property int navApp: nav.startsWith("app") ? parseInt(nav.slice(3)) : -1
  function move(d) {
    asking = ""
    const all = ["updates", nav === "mem" ? "mem" : "cpu", "htop"].concat(shown.map((x, i) => "app" + i))
    const i = all.indexOf(nav)
    nav = nav === "" ? all[d > 0 ? 0 : all.length - 1] : all[Math.max(0, Math.min(all.length - 1, i + d))]
  }
  function activate() {
    const id = shown[navApp]
    if (nav === "updates") updates.clicked()
    else if (nav === "cpu" || nav === "mem") sort = nav
    else if (nav === "htop") htop()
    else if (id) {
      if (Sys.stubborn(id)) Sys.kill(id)
      else if (asking === id) close(id)
      else ask(id)
    }
  }
  function ask(id) { if (Sys.byId[id]?.can && Sys.closing[id] === undefined) { asking = id; forget.restart() } }
  function close(id) { asking = ""; Sys.close(id) }
  Timer { id: forget; interval: 5000; onTriggered: panel.asking = "" }
  function htop() { Sys.open = false; Quickshell.execDetached(["ghostty", "-e", "htop"]) }

  FocusScope {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onPressed: e => {
      const k = e.key
      if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Tab) panel.move(1)
      else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_Backtab) panel.move(-1)
      else if (k === Qt.Key_Left || k === Qt.Key_H) { if (panel.nav === "mem") panel.nav = "cpu" }
      else if (k === Qt.Key_Right || k === Qt.Key_L) { if (panel.nav === "cpu") panel.nav = "mem" }
      else if (k === Qt.Key_Return || k === Qt.Key_Enter) panel.activate()
      else if (k === Qt.Key_Delete && panel.navApp >= 0) { if (panel.asking === "") panel.activate() }
      else return
      e.accepted = true
    }
    Keys.onEscapePressed: if (panel.asking !== "") panel.asking = ""; else Sys.open = false

    Flickable {
      anchors.fill: parent
      contentHeight: col.implicitHeight + 2 * Theme.sp.lg
      interactive: contentHeight > panel.room
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: col
        x: Theme.sp.lg
        y: Theme.sp.lg
        width: parent.width - 2 * Theme.sp.lg
        spacing: Theme.sp.md

        // ── uptime · updates ───────────────────────────────────────────────
        Section {
          host: panel
          order: 0
          count: 4
          width: parent.width
          Item {
            width: parent.width
            height: Theme.ctl.lg
            Row {
              anchors.verticalCenter: parent.verticalCenter
              spacing: Theme.sp.md
              Icon {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\u{f08c7}"
                size: Theme.display
                color: Theme.bright(Theme.hue.cpu)
              }
              Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.sp.xxs
                Label {
                  text: "System"
                  color: Theme.textHi
                  font.pixelSize: Theme.textLg
                  font.bold: true
                }
                Label {
                  text: panel.now ? "up " + Sys.duration(panel.now.uptime) : "…"
                  color: Theme.textLow
                  font.pixelSize: Theme.textSm
                }
              }
            }
            Button {
              id: updates
              readonly property bool some: Sys.updates > 0
              anchors { right: parent.right; verticalCenter: parent.verticalCenter }
              icon: "\u{f03d5}"
              iconColor: some ? Theme.accent : Theme.textMid
              text: Sys.updates < 0 ? (Sys.checking ? "checking…" : "updates?")
                  : some ? Sys.updates + (Sys.updates === 1 ? " update" : " updates") : "up to date"
              textColor: some ? Theme.textBody : Theme.textLow
              bold: some
              focused: panel.nav === "updates"
              onClicked: if (some) Sys.update(); else Sys.checkUpdates()
            }
          }
        }

        // ── the numbers ────────────────────────────────────────────────────
        Section {
          host: panel
          order: 1
          count: 4
          width: parent.width
          spacing: Theme.sp.sm
          Grid {
            id: tiles
            width: parent.width
            columns: 2
            spacing: Theme.sp.sm
            readonly property real cell: (width - spacing) / 2
            StatTile {
              width: tiles.cell
              icon: "\u{f0ee0}"
              title: "Processor"
              hue: Theme.hue.cpu
              value: panel.now ? Math.round(panel.now.cpu) + "%" : "–"
              note: panel.now?.ghz ? panel.now.ghz.toFixed(1) + " GHz" : ""
              past: Sys.cpuPast
              clickable: true
              on: panel.sort === "cpu"
              focused: panel.nav === "cpu"
              onClicked: panel.sort = "cpu"
            }
            StatTile {
              readonly property real share: panel.now ? panel.now.mem.used / panel.now.mem.total : 0
              width: tiles.cell
              icon: "\u{f035b}"
              title: "Memory"
              hue: Theme.hue.memory
              value: panel.now ? Math.round(share * 100) + "%" : "–"
              valueColor: share > 0.93 ? Theme.crit : share > 0.85 ? Theme.warn : Theme.bright(hue)
              note: panel.now ? Sys.size(panel.now.mem.used) + " of " + Sys.size(panel.now.mem.total) : ""
              past: Sys.memPast
              clickable: true
              on: panel.sort === "mem"
              focused: panel.nav === "mem"
              onClicked: panel.sort = "mem"
            }
            StatTile {
              readonly property int temp: panel.now?.temp ?? 0
              visible: !panel.now || panel.now.temp !== null
              width: tiles.cell
              icon: "\u{f050f}"
              title: "Temperature"
              hue: Theme.hue.temperature
              value: panel.now ? temp + "°" : "–"
              valueColor: temp >= 95 ? Theme.crit : temp >= 85 ? Theme.warn : Theme.bright(hue)
              note: (panel.now?.fan ?? null) === null ? "" : panel.now.fan > 0 ? "fan " + panel.now.fan : "fan off"
              past: Sys.tempPast
            }
            StatTile {
              readonly property real share: panel.now ? 1 - panel.now.disk.free / panel.now.disk.total : 0
              width: tiles.cell
              icon: "\u{f02ca}"
              title: "Disk"
              hue: Theme.hue.disk
              value: panel.now ? Math.round(share * 100) + "%" : "–"
              valueColor: share > 0.95 ? Theme.crit : share > 0.9 ? Theme.warn : Theme.bright(hue)
              note: panel.now ? Sys.size(panel.now.disk.free) + " free" : ""
              level: share
            }
          }

          // awake, the card costs battery: that's what the yellow is for
          Rectangle {
            readonly property var gpu: panel.now?.gpu ?? null
            visible: gpu !== null
            width: parent.width
            height: Theme.ctl.md
            radius: Theme.radius
            color: Theme.control
            Icon {
              id: card
              x: Theme.sp.md
              anchors.verticalCenter: parent.verticalCenter
              glyph: "\u{f08ae}"
              color: parent.gpu?.awake ? Theme.warn : Theme.textMid
            }
            Label {
              anchors { left: card.right; leftMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
              text: "NVIDIA"
              color: Theme.textMid
              font.pixelSize: Theme.textSm
            }
            Label {
              readonly property var gpu: parent.gpu
              anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
              text: !gpu?.awake ? "asleep"
                  : gpu.load === undefined ? "awake"
                  : "awake · " + gpu.load + "% · " + gpu.temp + "° · " + Sys.size(gpu.mem)
              color: gpu?.awake ? Theme.textBody : Theme.textLow
              font.pixelSize: Theme.textSm
            }
          }
        }

        // ── the apps ───────────────────────────────────────────────────────
        Section {
          host: panel
          order: 2
          count: 4
          width: parent.width
          Rectangle {
            width: parent.width
            height: Theme.ctl.md + Theme.sp.xs + list.height + Theme.sp.xs
            radius: Theme.radius
            color: Theme.well

            Label {
              x: Theme.sp.md
              height: Theme.ctl.md + Theme.sp.xs
              verticalAlignment: Text.AlignVCenter
              text: panel.sort === "cpu" ? "Busiest apps" : "Biggest apps"
              color: Theme.textHi
              font.bold: true
            }
            Button {
              anchors { right: parent.right; rightMargin: Theme.sp.xs }
              y: (Theme.ctl.md + Theme.sp.xs - height) / 2
              size: Theme.ctl.sm
              padding: Theme.sp.sm
              text: "htop"
              textSize: Theme.textXs
              bold: false
              focused: panel.nav === "htop"
              onClicked: panel.htop()
            }

            ListView {
              id: list
              y: Theme.ctl.md + Theme.sp.xs
              width: parent.width
              // room for all of them from the start: the card doesn't grow twice
              height: panel.rows * (Theme.ctl.md + spacing) - spacing
              spacing: Theme.sp.xxs
              interactive: false
              clip: true
              model: ScriptModel { values: panel.shown }
              HoverHandler { id: listHover }
              delegate: AppRow {
                required property string modelData
                required property int index
                // it's gone from the numbers a moment before its row is
                property var last: ({ id: modelData, name: "", pids: [], cpu: 0, mem: 0, can: false })
                readonly property var fresh: Sys.byId[modelData] ?? null
                onFreshChanged: if (fresh) last = fresh
                Component.onCompleted: if (fresh) last = fresh
                width: list.width
                app: fresh ?? last
                sort: panel.sort
                share: Math.min(1, app[panel.sort] / panel.biggest)
                focused: panel.navApp === index
                asking: panel.asking === modelData
                onAsk: panel.ask(modelData)
                onClose: panel.close(modelData)
                onForce: Sys.kill(modelData)
              }
              add: Transition { Anim { property: "opacity"; from: 0; to: 1; kind: "list" } }
              remove: Transition { Anim { property: "opacity"; to: 0; kind: "exit" } }
              // (a row can move while it still fades in: finish that too)
              move: Transition {
                Anim { property: "y"; kind: "list" }
                Anim { property: "opacity"; to: 1; kind: "list" }
              }
              displaced: Transition {
                Anim { property: "y"; kind: "list" }
                Anim { property: "opacity"; to: 1; kind: "list" }
              }
            }
          }
        }
      }
    }
  }
}
