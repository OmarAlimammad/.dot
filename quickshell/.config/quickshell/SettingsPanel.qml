// SettingsPanel.qml — every control in one place, dropping down in the
// top-right corner (state in Settings.qml):
//
//   battery and time left · the notifications button (the history)
//   power profile: saver | balanced | performance
//   [ Wi-Fi ▾ ] [ Bluetooth ▾ ]         ▾ unfolds the networks / devices
//     (on a cable the first one is Ethernet; Wi-Fi's on / off is then in its list)
//   do not disturb · caffeine · night light · grayscale · layout
//   screenshot · record the screen (while it records: stop, and the time)
//   volume ▾ (the outputs) · microphone ▾ (the inputs) · brightness · night light
//   Spotify: cover, track, controls, seek bar, cava bars behind (MediaCard.qml)
//   lock · suspend · log out · reboot · shut down (all but lock: click twice)
//
// Click outside or press Esc to close.
//
// Keyboard: ↑ ↓ (or j k, Tab) move between rows, ← → (h l) along a row and
// change a slider, Enter clicks what has the aqua outline. On the volume and
// the microphone, Enter mutes and Space unfolds the outputs / inputs. The
// outline shows from the first arrow press.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Bluetooth

DropPanel {
  id: panel

  name: "settings"
  cardWidth: 400
  cardHeight: col.implicitHeight + 2 * Theme.sp.lg
  onDismissed: Settings.open = false

  // ── audio ──────────────────────────────────────────────────────────────────
  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNode source: Pipewire.defaultAudioSource
  readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
  readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
  PwObjectTracker { objects: [panel.sink, panel.source].concat(panel.outputs, panel.inputs) }

  readonly property bool sinkReady: sink?.ready ?? false
  readonly property bool sourceReady: (source?.ready ?? false) && source.audio !== null
  // stays while the default moves from one microphone to another
  readonly property bool micShown: sourceReady || inputs.length > 0
  function isBluetooth(n) { return (n?.properties["device.api"] ?? "") === "bluez5" }

  // ── battery ────────────────────────────────────────────────────────────────
  readonly property UPowerDevice bat: Power.bat
  readonly property int capacity: Power.capacity
  readonly property bool charging: Power.charging
  readonly property bool full: Power.full
  readonly property bool plugged: Power.plugged
  function duration(seconds) { return Power.duration(seconds) }

  // ── Bluetooth ──────────────────────────────────────────────────────────────
  readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
  readonly property bool btOn: adapter?.enabled ?? false
  readonly property var btDevices: {
    if (!adapter) return []
    const l = adapter.devices.values.filter(d =>
      d.connected || d.paired || (adapter.discovering && d.name && d.name !== d.address
                                  && !/^([0-9A-F]{2}[-:]){5}/i.test(d.name)))
    l.sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)
                     || a.name.localeCompare(b.name))
    return l
  }
  readonly property var btConnected: btDevices.filter(d => d.connected)
  function btIcon(d) {
    const i = d.icon ?? ""
    return i.includes("headset") || i.includes("headphone") ? "\u{f02cb}"
         : i.includes("audio") ? "\u{f04c3}"
         : i.includes("mouse") ? "\u{f037d}"
         : i.includes("keyboard") ? "\u{f030c}"
         : i.includes("phone") ? "\u{f011c}"
         : i.includes("computer") ? "\u{f0322}"
         : "\u{f00af}"
  }
  function stopBtScan() { if (adapter && adapter.discovering) adapter.discovering = false }
  Connections {
    target: Settings
    function onSectionChanged() { if (Settings.section !== "bluetooth") panel.stopBtScan() }
  }
  Component.onDestruction: stopBtScan()

  // ── Wi-Fi ──────────────────────────────────────────────────────────────────
  readonly property var wifi: Settings.wifi
  readonly property bool wifiOn: wifi.available && wifi.powered
  readonly property var wifiNow: (wifi.networks ?? []).find(n => n.connected) ?? null
  // connected by cable: { device, speed }, else null
  readonly property var ethernet: wifi.ethernet ?? null
  function linkSpeed(mbit) {
    return mbit >= 1000 ? mbit / 1000 + " Gb/s" : mbit > 0 ? mbit + " Mb/s" : ""
  }
  function wifiIcon(signal) {
    return signal >= 75 ? "\u{f0928}" : signal >= 50 ? "\u{f0925}"
         : signal >= 25 ? "\u{f0922}" : "\u{f091f}"
  }

  // ── Spotify (MediaCard.qml) ────────────────────────────────────────────────
  // cava: bars to dance behind the track, only while it plays
  property var bars: []
  Process {
    running: Media.playing
    command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
    stdout: SplitParser {
      onRead: line => panel.bars = line.split(";").filter(v => v !== "").map(Number)
    }
    onRunningChanged: if (!running) panel.bars = []
  }

  // ── actions (the mouse and the keyboard both use these) ─────────────────────
  function openNotifs() { Notifs.panelOpen = true }      // closes this panel
  function wifiToggle() { if (wifi.available) Settings.setWifiPower(!wifi.powered) }
  // the tile: there's no switching a cable off, so on Ethernet it unfolds the list
  function netClick() { if (ethernet) Settings.unfold("wifi"); else wifiToggle() }
  function btToggle() { if (adapter) adapter.enabled = !adapter.enabled }
  function hiddenClick() { Settings.hiddenOpen ? Settings.closeHidden() : Settings.openHidden() }
  function netAction(n) { n.connected ? Settings.disconnect() : Settings.forget(n) }
  function devClick(d) {
    if (d.connected) return
    if (d.paired) d.connect()
    else { d.trusted = true; d.pair() }
  }
  function devAction(d) { d.connected ? d.disconnect() : d.forget() }
  function setVolume(v) {
    if (sinkReady) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)) }
  }
  function toggleMute() { if (sinkReady) sink.audio.muted = !sink.audio.muted }
  function setMic(v) {
    if (sourceReady) { source.audio.muted = false; source.audio.volume = Math.max(0, Math.min(1, v)) }
  }
  function toggleMic() { if (sourceReady) source.audio.muted = !source.audio.muted }

  readonly property var wifiButtons: (ethernet && wifi.available ? [
    { label: wifiOn ? "turn off" : "turn on", act: () => wifiToggle() },
  ] : []).concat([
    { icon: "\u{f0450}", label: "scan", act: () => Settings.scanWifi() },
    { label: "iwctl", act: () => { Settings.open = false
        Quickshell.execDetached(["ghostty", "--class=rice.floating", "-e", "iwctl"]) } },
  ])
  readonly property var btButtons: [
    { icon: adapter?.discovering ? "\u{f04db}" : "\u{f0450}", label: adapter?.discovering ? "stop" : "search",
      act: () => { if (adapter && btOn) adapter.discovering = !adapter.discovering } },
    { label: "blueman", act: () => { Settings.open = false; Quickshell.execDetached(["blueman-manager"]) } },
  ]
  readonly property var outButtons: [
    { label: "pavucontrol", act: () => { Settings.open = false; Quickshell.execDetached(["pavucontrol"]) } },
  ]
  readonly property var inButtons: [    // straight to its Input Devices tab
    { label: "pavucontrol", act: () => { Settings.open = false; Quickshell.execDetached(["pavucontrol", "--tab=4"]) } },
  ]
  readonly property var toggleActs: [
    () => Notifs.toggleDnd(), () => Toggles.toggleCaffeine(), () => Toggles.toggleNight(),
    () => Toggles.toggleGrayscale(), () => Toggles.toggleLayout(),
  ]
  // Both close the panel, and wait until it's gone: it shouldn't be in there.
  readonly property var captureActs: [
    () => { Settings.open = false; Shot.take(false, true) },
    () => {
      Settings.open = false
      if (Record.running) Record.stop()
      else if (!Record.starting) Shot.take(true, true)
    },
  ]
  readonly property var powerItems: Settings.powerItems

  // what the unfolded lists show (the keyboard walks these)
  readonly property var shownNets: wifiOn && Settings.section === "wifi" ? (wifi.networks ?? []) : []
  readonly property var shownDevs: btOn && Settings.section === "bluetooth" ? btDevices : []
  readonly property var shownOuts: Settings.section === "output" ? outputs : []
  readonly property var shownIns: Settings.section === "input" ? inputs : []

  // ── keyboard ───────────────────────────────────────────────────────────────
  // The rows top to bottom, each with how many stops it has. The outline is
  // on (navId, navC); navId "" = not shown yet.
  readonly property var navRows: {
    const r = [{ id: "notif", n: 1 }, { id: "profile", n: profiles.items.length }, { id: "net", n: 4 }]
    if (Settings.section === "wifi") {
      r.push({ id: "wifibtn", n: wifiButtons.length })
      shownNets.forEach((x, i) => r.push({ id: "wifi:" + i, n: x.connected || x.known ? 2 : 1 }))
      if (wifiOn) r.push({ id: "hidden", n: 1 })
    }
    if (Settings.section === "bluetooth") {
      r.push({ id: "btbtn", n: btButtons.length })
      shownDevs.forEach((d, i) => r.push({ id: "bt:" + i, n: d.connected || d.paired ? 2 : 1 }))
    }
    r.push({ id: "toggles", n: 5 }, { id: "capture", n: 2 }, { id: "vol", n: 1, slider: true })
    if (Settings.section === "output") {
      r.push({ id: "outbtn", n: outButtons.length })
      shownOuts.forEach((o, i) => r.push({ id: "out:" + i, n: 1 }))
    }
    if (micShown) r.push({ id: "mic", n: 1, slider: true })
    if (micShown && Settings.section === "input") {
      r.push({ id: "inbtn", n: inButtons.length })
      shownIns.forEach((o, i) => r.push({ id: "in:" + i, n: 1 }))
    }
    if (Settings.brightness >= 0) r.push({ id: "bright", n: 1, slider: true })
    r.push({ id: "night", n: 1, slider: true })
    if (Media.active) r.push({ id: "media", n: 3 })
    r.push({ id: "power", n: 5 })
    return r
  }
  property string navId: ""
  property int navC: 0
  function nf(id, c) { return navId === id && navC === (c ?? 0) }

  function moveRow(d) {
    if (navId === "") { navId = navRows[d > 0 ? 0 : navRows.length - 1].id; navC = 0; return }
    let i = navRows.findIndex(r => r.id === navId)
    i = Math.max(0, Math.min(navRows.length - 1, (i < 0 ? 0 : i) + d))
    navId = navRows[i].id
    navC = Math.min(navC, navRows[i].n - 1)
  }
  function side(d) {
    const row = navRows.find(r => r.id === navId)
    if (!row) { moveRow(1); return }
    if (row.id === "vol") setVolume((sinkReady ? sink.audio.volume : 0) + d * 0.05)
    else if (row.id === "mic") setMic((sourceReady ? source.audio.volume : 0) + d * 0.05)
    else if (row.id === "bright") Settings.setBrightness(Settings.brightness + d * 5)
    else if (row.id === "night") Toggles.setNightWarmth(Toggles.nightWarmth + d * 0.05)
    else navC = Math.max(0, Math.min(row.n - 1, navC + d))
  }
  function activate(space) {
    const id = navId, c = navC
    const at = (list, prefix) => list[parseInt(id.slice(prefix.length))]
    if (id === "notif") openNotifs()
    else if (id === "profile") PowerProfiles.profile = profiles.items[c].p
    else if (id === "net") [netClick, () => Settings.unfold("wifi"), btToggle, () => Settings.unfold("bluetooth")][c]()
    else if (id === "wifibtn") wifiButtons[c].act()
    else if (id === "hidden") hiddenClick()
    else if (id === "btbtn") btButtons[c].act()
    else if (id === "outbtn") outButtons[c].act()
    else if (id === "inbtn") inButtons[c].act()
    else if (id.startsWith("wifi:")) { const n = at(shownNets, "wifi:"); if (n) c === 0 ? Settings.connect(n) : netAction(n) }
    else if (id.startsWith("bt:")) { const d = at(shownDevs, "bt:"); if (d) c === 0 ? devClick(d) : devAction(d) }
    else if (id.startsWith("out:")) { const o = at(shownOuts, "out:"); if (o) Pipewire.preferredDefaultAudioSink = o }
    else if (id.startsWith("in:")) { const o = at(shownIns, "in:"); if (o) Pipewire.preferredDefaultAudioSource = o }
    else if (id === "toggles") toggleActs[c]()
    else if (id === "capture") captureActs[c]()
    else if (id === "vol") space ? Settings.unfold("output") : toggleMute()
    else if (id === "mic") space ? Settings.unfold("input") : toggleMic()
    else if (id === "night") Toggles.toggleNight()
    else if (id === "media") media.act(c)
    else if (id === "power") Settings.power(powerItems[c].key, powerItems[c].cmd, powerItems[c].confirm)
  }

  // the password box gives the keys back when it goes away
  Connections {
    target: Settings
    function onAskingChanged() { if (Settings.asking === "") keys.forceActiveFocus() }
    function onHiddenOpenChanged() { if (!Settings.hiddenOpen && Settings.asking === "") keys.forceActiveFocus() }
  }

  // … really: a box that's gone would keep them, being the last one focused
  function leave(box) {
    if (!box.focus) return
    box.focus = false
    if (Settings.asking === "" && !Settings.hiddenOpen) keys.forceActiveFocus()
  }

  // the card takes the keys (after a reopen on its way out too)
  Connections {
    target: Settings
    function onOpenChanged() { if (Settings.open) { panel.navId = ""; keys.forceActiveFocus() } }
  }

  // ───────────────────────────────────────────────────────────────────────────
  FocusScope {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onPressed: e => {
      const k = e.key
      if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Tab) panel.moveRow(1)
      else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_Backtab) panel.moveRow(-1)
      else if (k === Qt.Key_Left || k === Qt.Key_H) panel.side(-1)
      else if (k === Qt.Key_Right || k === Qt.Key_L) panel.side(1)
      else if (k === Qt.Key_Return || k === Qt.Key_Enter) panel.activate(false)
      else if (k === Qt.Key_Space) panel.activate(true)
      else return
      e.accepted = true
    }
    // Esc steps back first: a "Sure?" or a password prompt; then it closes.
    Keys.onEscapePressed: {
      if (Settings.confirming !== "") Settings.confirming = ""
      else if (Settings.asking !== "") Settings.asking = ""
      else if (Settings.hiddenOpen) Settings.closeHidden()
      else Settings.open = false
    }

    // Every press in the card passes through here first: anything but the
    // "Sure?" tile itself says "no" to it, then the press goes on to whatever
    // is underneath. (A click outside the card closes the panel anyway.)
    MouseArea {
      anchors.fill: parent
      z: 100
      onPressed: mouse => {
        mouse.accepted = false
        const p = powerRow.mapFromItem(keys, mouse.x, mouse.y)
        const tile = powerRow.childAt(p.x, p.y)
        if (!tile || !tile.asking) Settings.confirming = ""
      }
    }

    // taller than the screen (a long list unfolded on a small one): it scrolls
    Flickable {
      id: flick
      anchors.fill: parent
      contentHeight: col.implicitHeight + 2 * Theme.sp.lg
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: col
        x: Theme.sp.lg
        y: Theme.sp.lg
        width: parent.width - 2 * Theme.sp.lg
        spacing: Theme.sp.md

        // ── battery · notifications ────────────────────────────────────────
        Section {
          host: panel
          order: 0
          width: parent.width
          Item {
            width: parent.width
            height: Theme.ctl.lg

            Row {
              anchors.verticalCenter: parent.verticalCenter
              spacing: Theme.sp.md
              Icon {
                anchors.verticalCenter: parent.verticalCenter
                glyph: Power.icon
                size: Theme.display
                color: Power.critical ? Theme.crit : Power.warning ? Theme.warn : Theme.bright(Theme.hue.battery)
              }
              Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.sp.xxs
                Label {
                  text: Power.present ? panel.capacity + "%" : "No battery"
                  color: Theme.textHi
                  font.pixelSize: Theme.textLg
                  font.bold: true
                }
                Label {
                  visible: Power.present
                  text: panel.charging
                        ? "charging" + (panel.bat.timeToFull > 0 ? " · full in " + panel.duration(panel.bat.timeToFull) : "")
                      : panel.full ? "full"
                      : panel.plugged ? "plugged in"
                      : (panel.bat?.timeToEmpty > 0 ? panel.duration(panel.bat.timeToEmpty) + " left" : "on battery")
                        + (panel.bat?.changeRate > 0 ? " · " + panel.bat.changeRate.toFixed(1) + " W" : "")
                  color: Theme.textLow
                  font.pixelSize: Theme.textSm
                }
              }
            }

            // the notifications: the bell, how many, and the history on click
            Button {
              readonly property int count: Notifs.history.length
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
              iconColor: Notifs.dnd ? Theme.bright(Theme.hue.dnd) : count > 0 ? Theme.bright(Theme.hue.notifs) : Theme.textMid
              text: count > 0 ? count : "none"
              textColor: count > 0 ? Theme.textBody : Theme.textLow
              bold: count > 0
              focused: panel.nf("notif")
              onClicked: panel.openNotifs()
            }
          }
        }

        // ── power profile: one highlight that glides to the chosen one ─────
        Section {
          host: panel
          order: 1
          width: parent.width
          Rectangle {
            id: profiles
            width: parent.width
            height: Theme.ctl.md
            radius: Theme.radius
            color: Theme.control
            readonly property var items: [
              { p: PowerProfile.PowerSaver, icon: "\u{f032a}", label: "saver", hue: Theme.hue.saver },
              { p: PowerProfile.Balanced, icon: "\u{f05d1}", label: "balanced", hue: Theme.hue.balanced },
            ].concat(PowerProfiles.hasPerformanceProfile
              ? [{ p: PowerProfile.Performance, icon: "\u{f04c5}", label: "performance", hue: Theme.hue.performance }] : [])
            readonly property int chosen: Math.max(0, items.findIndex(i => i.p === PowerProfiles.profile))
            readonly property real cell: width / items.length

            Rectangle {
              x: profiles.chosen * profiles.cell
              width: profiles.cell
              height: parent.height
              radius: Theme.radius
              color: Theme.onFill(profiles.items[profiles.chosen].hue, false, false)
              Behavior on x { enabled: panel.reveal.progress === 1; Anim {} }
              Behavior on color { CAnim { duration: Theme.dur.state } }
            }

            Repeater {
              model: profiles.items
              MouseArea {
                id: seg
                required property var modelData
                required property int index
                readonly property bool on: profiles.chosen === index
                x: index * profiles.cell
                width: profiles.cell
                height: profiles.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: PowerProfiles.profile = modelData.p

                Rectangle {
                  anchors.fill: parent
                  color: seg.on ? Theme.alpha(Theme.controlHover, 0)
                       : seg.pressed ? Theme.controlPressed
                       : seg.containsMouse ? Theme.controlHover : Theme.alpha(Theme.controlHover, 0)
                  Behavior on color { CAnim {} }
                }
                Row {
                  anchors.centerIn: parent
                  spacing: Theme.sp.sm
                  Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: seg.modelData.icon
                    size: Theme.fontSize
                    color: seg.on ? Theme.bright(seg.modelData.hue) : Theme.textMid
                  }
                  Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: seg.modelData.label
                    color: seg.on ? Theme.textHi : Theme.textLow
                    font.pixelSize: Theme.textSm
                    font.bold: seg.on
                    Behavior on color { CAnim {} }
                  }
                }
                FocusRing { shown: panel.nf("profile", seg.index) }
              }
            }
          }
        }

        // ── Wi-Fi · Bluetooth, and their lists ────────────────────────────
        // (no spacing: a list brings its own gap, which slides open with it
        // instead of appearing at once)
        Section {
          host: panel
          order: 2
          width: parent.width
          Row {
            width: parent.width
            spacing: Theme.sp.sm
            Tile {
              wide: true
              width: (parent.width - parent.spacing) / 2
              available: panel.ethernet !== null || panel.wifi.available || !Settings.wifiReady
              on: panel.ethernet !== null || panel.wifiOn
              hue: Theme.hue.wifi
              icon: panel.ethernet ? "\u{f0200}" : !panel.wifiOn ? "\u{f092e}" : panel.wifiNow ? panel.wifiIcon(panel.wifiNow.signal) : "\u{f092f}"
              title: panel.ethernet ? "Ethernet" : "Wi-Fi"
              sub: !Settings.wifiReady ? "checking…"
                 : panel.ethernet ? panel.linkSpeed(panel.ethernet.speed) || "connected"
                 : !panel.wifi.available ? "no Wi-Fi device"
                 : !panel.wifi.powered ? "off"
                 : Settings.busy !== "" ? "connecting…"
                 : panel.wifiNow ? panel.wifiNow.name
                 : panel.wifi.state === "connecting" ? "connecting…" : "not connected"
              unfolded: Settings.section === "wifi"
              focused: panel.nf("net", 0)
              chevFocused: panel.nf("net", 1)
              onClicked: panel.netClick()
              onChevronClicked: Settings.unfold("wifi")
            }
            Tile {
              wide: true
              width: (parent.width - parent.spacing) / 2
              available: panel.adapter !== null
              on: panel.btOn
              hue: Theme.hue.bluetooth
              icon: panel.btOn ? (panel.btConnected.length > 0 ? "\u{f00b1}" : "\u{f00af}") : "\u{f00b2}"
              title: "Bluetooth"
              sub: !panel.adapter ? "no adapter"
                 : !panel.btOn ? "off"
                 : panel.btConnected.length === 0 ? "on"
                 : panel.btConnected.map(d => d.name + (d.batteryAvailable ? " · " + Math.round(d.battery * 100) + "%" : "")).join(", ")
              unfolded: Settings.section === "bluetooth"
              focused: panel.nf("net", 2)
              chevFocused: panel.nf("net", 3)
              onClicked: panel.btToggle()
              onChevronClicked: Settings.unfold("bluetooth")
            }
          }

          // the Wi-Fi networks
          Fold {
            open: Settings.section === "wifi"
            title: (panel.ethernet ? "Wi-Fi networks" : "Networks") + (panel.wifi.scanning ? " · scanning…" : "")
            buttons: panel.wifiButtons
            focusIndex: panel.navId === "wifibtn" ? panel.navC : -1
            error: Settings.error
            keepRows: panel.wifiOn        // "Hidden network…" is always there
            empty: !Settings.wifiReady ? "Checking…" : !panel.wifi.available ? "No Wi-Fi device" : !panel.wifiOn ? "Wi-Fi is off"
                 : (panel.wifi.networks ?? []).length === 0 ? (panel.wifi.scanning ? "Looking for networks…" : "No networks found") : ""

            RowList {
              id: nets
              extra: Settings.asking !== "" ? Theme.ctl.lg : 0
              Repeater {
                // by place: a new list, every few seconds, fills in the same rows
                // (new ones would send the list back to its top)
                model: ScriptModel { values: panel.wifiOn ? (panel.wifi.networks ?? []).map((n, i) => i) : [] }
                Column {
                  id: netItem
                  required property int index
                  readonly property var modelData: panel.wifi.networks?.[index] ?? { name: "", signal: 0, connected: false, known: false }
                  width: parent.width
                  readonly property bool here: panel.navId === "wifi:" + index
                  onHereChanged: if (here) nets.show(netItem)
                  onHeightChanged: if (Settings.asking === modelData.name) nets.show(netItem)
                  SettingsRow {
                    focused: panel.nf("wifi:" + netItem.index, 0)
                    actionFocused: panel.nf("wifi:" + netItem.index, 1)
                    icon: panel.wifiIcon(netItem.modelData.signal)
                    title: netItem.modelData.name
                    active: netItem.modelData.connected
                    hue: Theme.hue.wifi
                    note: netItem.modelData.connected ? "connected"
                        : Settings.busy === netItem.modelData.name ? "connecting…"
                        : netItem.modelData.known ? "saved"
                        : netItem.modelData.type === "open" ? "open" : ""
                    noteIcon: note === "" ? "\u{f033e}" : ""
                    action: netItem.modelData.connected ? "disconnect" : netItem.modelData.known ? "forget" : ""
                    onClicked: Settings.connect(netItem.modelData)
                    onActionClicked: panel.netAction(netItem.modelData)
                  }
                  // the password, for a network iwd doesn't know yet
                  Item {
                    visible: Settings.asking === netItem.modelData.name
                    width: parent.width
                    height: Theme.ctl.lg
                    Rectangle {
                      x: 2 * Theme.sp.md + Theme.iconSm
                      width: parent.width - x - Theme.sp.md
                      height: Theme.ctl.md
                      radius: Theme.radius
                      anchors.verticalCenter: parent.verticalCenter
                      color: Theme.control
                      FocusRing { shown: pass.activeFocus }
                      TextInput {
                        id: pass
                        anchors.fill: parent
                        anchors.leftMargin: Theme.sp.md
                        anchors.rightMargin: Theme.sp.md
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.textBody
                        font.family: Theme.font
                        font.pixelSize: Theme.textMd
                        clip: true
                        text: Settings.password
                        onTextEdited: Settings.password = text
                        // (onAccepted would let the key through to the panel's own Enter as well)
                        Keys.onReturnPressed: Settings.connect(netItem.modelData)
                        Keys.onEnterPressed: Settings.connect(netItem.modelData)
                        Keys.onEscapePressed: Settings.asking = ""
                        onVisibleChanged: if (visible) forceActiveFocus(); else panel.leave(pass)
                        Label {
                          visible: pass.text === ""
                          anchors.verticalCenter: parent.verticalCenter
                          text: "Password, then Enter"
                          color: Theme.textOff
                        }
                      }
                    }
                  }
                }
              }
            }

            // a network that doesn't show its name
            SettingsRow {
              visible: panel.wifiOn
              focused: panel.nf("hidden", 0)
              icon: "\u{f0209}"
              title: "Hidden network…"
              dim: !Settings.hiddenOpen
              note: Settings.hiddenBusy ? "connecting…" : ""
              onClicked: panel.hiddenClick()
            }
            Column {
              visible: panel.wifiOn && Settings.hiddenOpen
              x: 2 * Theme.sp.md + Theme.iconSm
              width: parent.width - x - Theme.sp.md
              topPadding: Theme.sp.xs
              bottomPadding: Theme.sp.xs
              spacing: Theme.sp.xs
              onVisibleChanged: {
                if (visible) (Settings.hiddenName === "" ? hiddenName : hiddenPass).input.forceActiveFocus()
                else { panel.leave(hiddenName.input); panel.leave(hiddenPass.input) }
              }
              Field {
                id: hiddenName
                width: parent.width
                hint: "Name, exactly as it's written"
                maximumLength: 32
                text: Settings.hiddenName
                onEdited: t => Settings.hiddenName = t
                onAccepted: if (text !== "") hiddenPass.input.forceActiveFocus()
                onCancelled: Settings.closeHidden()
                input.KeyNavigation.tab: hiddenPass.input
                input.KeyNavigation.down: hiddenPass.input
              }
              Field {
                id: hiddenPass
                width: parent.width
                hint: "Password, if it has one"
                secret: true
                text: Settings.password
                onEdited: t => Settings.password = t
                onAccepted: Settings.hiddenName === "" ? hiddenName.input.forceActiveFocus() : Settings.connectHidden()
                onCancelled: Settings.closeHidden()
                input.KeyNavigation.backtab: hiddenName.input
                input.KeyNavigation.tab: hiddenName.input
                input.KeyNavigation.up: hiddenName.input
              }
            }
          }

          // the Bluetooth devices
          Fold {
            open: Settings.section === "bluetooth"
            title: panel.adapter?.discovering ? "Devices · searching…" : "Devices"
            buttons: panel.btButtons
            focusIndex: panel.navId === "btbtn" ? panel.navC : -1
            empty: !panel.adapter ? "No Bluetooth adapter" : !panel.btOn ? "Bluetooth is off"
                 : panel.btDevices.length > 0 ? "" : panel.adapter.discovering ? "Looking for devices…"
                 : "No devices yet: search to find some"

            RowList {
              id: devs
              Repeater {
                model: ScriptModel { values: panel.btOn ? panel.btDevices : [] }
                SettingsRow {
                  id: devItem
                  required property BluetoothDevice modelData
                  required property int index
                  readonly property bool here: panel.navId === "bt:" + index
                  onHereChanged: if (here) devs.show(devItem)
                  focused: panel.nf("bt:" + index, 0)
                  actionFocused: panel.nf("bt:" + index, 1)
                  icon: panel.btIcon(modelData)
                  title: modelData.name || modelData.address
                  active: modelData.connected
                  hue: Theme.hue.bluetooth
                  dim: !modelData.paired
                  note: modelData.state === BluetoothDeviceState.Connecting ? "connecting…"
                      : modelData.state === BluetoothDeviceState.Disconnecting ? "disconnecting…"
                      : modelData.pairing ? "pairing…"
                      : modelData.connected
                        ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "% · " : "") + "connected"
                      : modelData.paired ? "paired" : "new"
                  action: modelData.connected ? "disconnect" : modelData.paired ? "forget" : ""
                  onClicked: panel.devClick(modelData)
                  onActionClicked: panel.devAction(modelData)
                }
              }
            }
          }
        }

        // ── toggles ────────────────────────────────────────────────────────
        Section {
          host: panel
          order: 3
          width: parent.width
          Row {
            id: toggles
            width: parent.width
            spacing: Theme.sp.xs
            readonly property var items: [
              { icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}", title: "Quiet", on: Notifs.dnd, hue: Theme.hue.dnd },
              { icon: "\u{f0176}", title: "Caffeine", on: Toggles.caffeine, hue: Theme.hue.caffeine },
              { icon: "\u{f0594}", title: "Night", on: Toggles.night, hue: Theme.hue.night },
              { icon: "\u{f0301}", title: "Gray", on: Toggles.grayscale, hue: Theme.hue.grayscale },
              { icon: Toggles.layout === "scrolling" ? "\u{f056c}" : "\u{f0574}",
                title: Toggles.layout === "scrolling" ? "Scrolling" : "Dwindle", on: true, hue: Theme.hue.layout },
            ]
            Repeater {
              model: 5                    // not the list: a toggle flipping keeps its tile
              Tile {
                required property int index
                readonly property var t: toggles.items[index]
                width: (toggles.width - 4 * toggles.spacing) / 5
                icon: t.icon
                title: t.title
                on: t.on
                hue: t.hue
                focused: panel.nf("toggles", index)
                onClicked: panel.toggleActs[index]()
              }
            }
          }
        }

        // ── screenshot · record ────────────────────────────────────────────
        Section {
          host: panel
          order: 3
          width: parent.width
          Row {
            width: parent.width
            spacing: Theme.sp.sm
            Button {
              width: (parent.width - parent.spacing) / 2
              icon: "\u{f0100}"
              iconColor: Theme.accent
              text: "Screenshot"
              focused: panel.nf("capture", 0)
              onClicked: panel.captureActs[0]()
            }
            Button {
              width: (parent.width - parent.spacing) / 2
              icon: Record.running ? "\u{f04db}" : "\u{f044a}"
              iconColor: Theme.bright(Theme.hue.record)
              text: Record.running ? "Stop  " + Record.time : "Record"
              on: Record.running
              hue: Theme.hue.record
              focused: panel.nf("capture", 1)
              onClicked: panel.captureActs[1]()
            }
          }
        }

        // ── sliders ────────────────────────────────────────────────────────
        Section {
          host: panel
          order: 4
          width: parent.width
          Slider {
            width: parent.width
            readonly property int pct: panel.sinkReady ? Math.round(panel.sink.audio.volume * 100) : 0
            icon: muted ? "\u{f075f}"
                : panel.isBluetooth(panel.sink) ? "\u{f02cb}"
                : pct >= 60 ? "\u{f057e}" : pct >= 25 ? "\u{f0580}" : "\u{f057f}"
            value: pct / 100
            muted: panel.sinkReady && panel.sink.audio.muted
            hue: Theme.hue.volume
            chevron: true
            unfolded: Settings.section === "output"
            focused: panel.nf("vol")
            onMoved: v => panel.setVolume(v)
            onIconClicked: panel.toggleMute()
            onChevronClicked: Settings.unfold("output")
          }

          // the outputs
          Fold {
            gap: Theme.sp.xs
            open: Settings.section === "output"
            title: "Output"
            buttons: panel.outButtons
            focusIndex: panel.navId === "outbtn" ? panel.navC : -1
            empty: panel.outputs.length === 0 ? "No outputs" : ""
            Repeater {
              model: panel.outputs
              SettingsRow {
                required property PwNode modelData
                required property int index
                focused: panel.nf("out:" + index)
                icon: panel.isBluetooth(modelData) ? "\u{f02cb}" : "\u{f04c3}"
                title: modelData.nickname || modelData.description || modelData.name
                active: modelData === panel.sink
                hue: Theme.hue.volume
                noteIcon: active ? "\u{f012c}" : ""
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
              }
            }
          }

          Slider {
            width: parent.width
            visible: panel.micShown
            readonly property bool off: panel.sourceReady && panel.source.audio.muted
            icon: off ? "\u{f036d}" : "\u{f036c}"
            value: panel.sourceReady ? panel.source.audio.volume : 0
            muted: off
            hue: Theme.hue.mic
            chevron: true
            unfolded: Settings.section === "input"
            focused: panel.nf("mic")
            onMoved: v => panel.setMic(v)
            onIconClicked: panel.toggleMic()
            onChevronClicked: Settings.unfold("input")
          }

          // the microphones
          Fold {
            gap: Theme.sp.xs
            open: panel.micShown && Settings.section === "input"
            title: "Input"
            buttons: panel.inButtons
            focusIndex: panel.navId === "inbtn" ? panel.navC : -1
            empty: panel.inputs.length === 0 ? "No microphones" : ""
            Repeater {
              model: panel.inputs
              SettingsRow {
                required property PwNode modelData
                required property int index
                focused: panel.nf("in:" + index)
                icon: panel.isBluetooth(modelData) ? "\u{f02cb}" : "\u{f036c}"
                title: modelData.nickname || modelData.description || modelData.name
                active: modelData === panel.source
                hue: Theme.hue.mic
                noteIcon: active ? "\u{f012c}" : ""
                onClicked: Pipewire.preferredDefaultAudioSource = modelData
              }
            }
          }

          Slider {
            width: parent.width
            visible: Settings.brightness >= 0
            icon: Settings.brightness >= 66 ? "\u{f00e0}" : Settings.brightness >= 33 ? "\u{f00df}" : "\u{f00de}"
            iconActs: false
            value: Settings.brightness / 100
            hue: Theme.hue.brightness
            focused: panel.nf("bright")
            onMoved: v => Settings.setBrightness(v * 100)
            onDragged: down => Settings.dragging = down
          }

          // night light: how warm; the icon turns it on / off
          Slider {
            width: parent.width
            icon: "\u{f0594}"
            value: Toggles.nightWarmth
            muted: !Toggles.night
            label: Toggles.night ? Toggles.nightLevel + "K" : "off"
            hue: Theme.hue.night
            focused: panel.nf("night")
            onMoved: v => Toggles.setNightWarmth(v)
            onIconClicked: Toggles.toggleNight()
          }
        }

        // ── Spotify ────────────────────────────────────────────────────────
        Section {
          host: panel
          order: 5
          width: parent.width
          visible: Media.active
          MediaCard {
            id: media
            width: parent.width
            bars: panel.bars
            focusIndex: panel.navId === "media" ? panel.navC : -1
          }
        }

        // ── power ──────────────────────────────────────────────────────────
        Section {
          host: panel
          order: 6
          width: parent.width
          Row {
            id: powerRow
            width: parent.width
            spacing: Theme.sp.xs
            Repeater {
              model: panel.powerItems
              Tile {
                required property var modelData
                required property int index
                readonly property bool asking: Settings.confirming === modelData.key
                width: (powerRow.width - 4 * powerRow.spacing) / 5
                focused: panel.nf("power", index)
                icon: modelData.icon
                title: asking ? "Sure?" : modelData.title
                on: asking
                hue: Theme.hue.power
                onClicked: Settings.power(modelData.key, modelData.cmd, modelData.confirm)
              }
            }
          }
        }
      }
    }
  }
}
