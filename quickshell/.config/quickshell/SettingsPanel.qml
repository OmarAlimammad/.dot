// SettingsPanel.qml — what you adjust or keep an eye on, dropping down in the
// top-right corner (state in Settings.qml). Rows like the menu's (PanelRow.qml,
// Slider.qml); what you only switch or start is in the menu (Menus.qml).
//
//   battery · time left
//   power mode ›                         saver, balanced, performance
//   Wi-Fi › · Bluetooth ›                the networks / devices
//     (on a cable the first one is Ethernet, with the Wi-Fi networks in it)
//   volume › (the outputs) · microphone › (the inputs) · brightness · night light
//   Spotify: cover, track, controls, seek bar, cava bars behind (MediaCard.qml)
//
// A click on a row unfolds its list; one on its icon switches it on / off, or
// mutes it. Click outside or press Esc to close.
//
// Keyboard: ↑ ↓ (or j k, Tab) move. Enter unfolds a row's list, Space switches
// it on / off or mutes it. ← → (h l) change a slider; on the other rows → goes
// into the list, and ← back out of it.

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
  cardWidth: 440                       // the menu's
  cardHeight: col.implicitHeight + 2 * Theme.sp.sm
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
  function wifiToggle() { if (wifi.available) Settings.setWifiPower(!wifi.powered) }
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

  function setMode(m) { PowerProfiles.profile = m.p; Settings.section = ""; if (navId !== "") navId = "mode" }

  readonly property var modes: [
    { p: PowerProfile.PowerSaver, icon: "\u{f032a}", label: "saver", hue: Theme.hue.saver },
    { p: PowerProfile.Balanced, icon: "\u{f05d1}", label: "balanced", hue: Theme.hue.balanced },
  ].concat(PowerProfiles.hasPerformanceProfile
    ? [{ p: PowerProfile.Performance, icon: "\u{f04c5}", label: "performance", hue: Theme.hue.performance }] : [])
  readonly property var mode: modes.find(m => m.p === PowerProfiles.profile) ?? modes[0]

  readonly property var wifiButtons: (wifi.available ? [
    { label: wifiOn ? "turn off" : "turn on", act: () => wifiToggle() },
  ] : []).concat([
    { icon: "\u{f0450}", label: "scan", act: () => Settings.scanWifi() },
    { label: "iwctl", act: () => { Settings.open = false
        Quickshell.execDetached(["ghostty", "--class=rice.floating", "-e", "iwctl"]) } },
  ])
  readonly property var btButtons: (adapter ? [
    { label: btOn ? "turn off" : "turn on", act: () => btToggle() },
  ] : []).concat([
    { icon: adapter?.discovering ? "\u{f04db}" : "\u{f0450}", label: adapter?.discovering ? "stop" : "search",
      act: () => { if (adapter && btOn) adapter.discovering = !adapter.discovering } },
    { label: "blueman", act: () => { Settings.open = false; Quickshell.execDetached(["blueman-manager"]) } },
  ])
  readonly property var outButtons: [
    { label: "pavucontrol", act: () => { Settings.open = false; Quickshell.execDetached(["pavucontrol"]) } },
  ]
  readonly property var inButtons: [    // straight to its Input Devices tab
    { label: "pavucontrol", act: () => { Settings.open = false; Quickshell.execDetached(["pavucontrol", "--tab=4"]) } },
  ]
  // what the unfolded lists show (the keyboard walks these)
  readonly property var shownNets: wifiOn && Settings.section === "wifi" ? (wifi.networks ?? []) : []
  readonly property var shownDevs: btOn && Settings.section === "bluetooth" ? btDevices : []
  readonly property var shownOuts: Settings.section === "output" ? outputs : []
  readonly property var shownIns: Settings.section === "input" ? inputs : []

  // ── keyboard ───────────────────────────────────────────────────────────────
  // The rows top to bottom, each with how many stops it has. The highlight is
  // on (navId, navC); navId "" = not shown yet.
  readonly property var lists: ({ mode: "mode", wifi: "wifi", bt: "bluetooth", vol: "output", mic: "input" })
  readonly property var navRows: {
    const r = [{ id: "mode", n: 1 }]
    if (Settings.section === "mode") modes.forEach((m, i) => r.push({ id: "mode:" + i, n: 1 }))
    r.push({ id: "wifi", n: 1 })
    if (Settings.section === "wifi") {
      r.push({ id: "wifibtn", n: wifiButtons.length })
      shownNets.forEach((x, i) => r.push({ id: "wifi:" + i, n: x.connected || x.known ? 2 : 1 }))
      if (wifiOn) r.push({ id: "hidden", n: 1 })
    }
    r.push({ id: "bt", n: 1 })
    if (Settings.section === "bluetooth") {
      r.push({ id: "btbtn", n: btButtons.length })
      shownDevs.forEach((d, i) => r.push({ id: "bt:" + i, n: d.connected || d.paired ? 2 : 1 }))
    }
    r.push({ id: "vol", n: 1 })
    if (Settings.section === "output") {
      r.push({ id: "outbtn", n: outButtons.length })
      shownOuts.forEach((o, i) => r.push({ id: "out:" + i, n: 1 }))
    }
    if (micShown) r.push({ id: "mic", n: 1 })
    if (micShown && Settings.section === "input") {
      r.push({ id: "inbtn", n: inButtons.length })
      shownIns.forEach((o, i) => r.push({ id: "in:" + i, n: 1 }))
    }
    if (Settings.brightness >= 0) r.push({ id: "bright", n: 1 })
    r.push({ id: "night", n: 1 })
    if (Media.active) r.push({ id: "media", n: 3 })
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
    else if (lists[row.id]) {
      if (d < 0) { if (Settings.section === lists[row.id]) Settings.section = "" }
      else if (Settings.section === lists[row.id]) moveRow(1)
      else Settings.section = lists[row.id]
    }
    else if (d < 0 && navC === 0 && row.id !== "media") {      // out of a list
      navId = rowOf(Settings.section)
      Settings.section = ""
    }
    else navC = Math.max(0, Math.min(row.n - 1, navC + d))
  }
  function fold(id) { if (navId !== "") { navId = id; navC = 0 } Settings.unfold(lists[id]) }      // a click on its row
  function rowOf(section) { return Object.keys(lists).find(k => lists[k] === section) ?? "" }
  function activate(space) {
    const id = navId, c = navC
    const at = (list, prefix) => list[parseInt(id.slice(prefix.length))]
    const flip = { wifi: wifiToggle, bt: btToggle, vol: toggleMute, mic: toggleMic, night: () => Toggles.toggleNight() }[id]
    if (flip && (space || !lists[id])) flip()
    else if (lists[id]) Settings.unfold(lists[id])
    else if (id === "wifibtn") wifiButtons[c].act()
    else if (id === "hidden") hiddenClick()
    else if (id === "btbtn") btButtons[c].act()
    else if (id === "outbtn") outButtons[c].act()
    else if (id === "inbtn") inButtons[c].act()
    else if (id.startsWith("mode:")) { const m = at(modes, "mode:"); if (m) setMode(m) }
    else if (id.startsWith("wifi:")) { const n = at(shownNets, "wifi:"); if (n) c === 0 ? Settings.connect(n) : netAction(n) }
    else if (id.startsWith("bt:")) { const d = at(shownDevs, "bt:"); if (d) c === 0 ? devClick(d) : devAction(d) }
    else if (id.startsWith("out:")) { const o = at(shownOuts, "out:"); if (o) Pipewire.preferredDefaultAudioSink = o }
    else if (id.startsWith("in:")) { const o = at(shownIns, "in:"); if (o) Pipewire.preferredDefaultAudioSource = o }
    else if (id === "media") media.act(c)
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
    function onOpenChanged() { if (Settings.open) { Qt.callLater(panel.start); keys.forceActiveFocus() } }
  }
  // opened at one of its lists (from the menu): the keyboard is there already
  function start() { navId = rowOf(Settings.section); navC = 0 }
  Component.onCompleted: Qt.callLater(start)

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
    // Esc steps back from a password first, then it closes.
    Keys.onEscapePressed: {
      if (Settings.asking !== "") Settings.asking = ""
      else if (Settings.hiddenOpen) Settings.closeHidden()
      else Settings.open = false
    }

    // taller than the screen (a long list unfolded on a small one): it scrolls
    Flickable {
      id: flick
      anchors.fill: parent
      contentHeight: col.implicitHeight + 2 * Theme.sp.sm
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: col
        x: Theme.sp.sm
        y: Theme.sp.sm
        width: parent.width - 2 * Theme.sp.sm

        // ── battery · power mode ───────────────────────────────────────────
        Section {
          host: panel
          order: 0
          count: 4
          width: parent.width
          PanelRow {
            icon: Power.icon
            hue: Power.critical ? Theme.crit : Power.warning ? Theme.warn : Theme.hue.battery
            title: Power.present ? panel.capacity + "%" : "No battery"
            note: !Power.present ? ""
                : panel.charging ? "charging" + (panel.bat.timeToFull > 0 ? " · full in " + panel.duration(panel.bat.timeToFull) : "")
                : panel.full ? "full"
                : panel.plugged ? "plugged in"
                : (panel.bat?.timeToEmpty > 0 ? panel.duration(panel.bat.timeToEmpty) + " left" : "on battery")
                  + (panel.bat?.changeRate > 0 ? " · " + panel.bat.changeRate.toFixed(1) + " W" : "")
          }
          PanelRow {
            icon: panel.mode.icon
            hue: panel.mode.hue
            title: "Power mode"
            note: panel.mode.label
            opens: true
            unfolded: Settings.section === "mode"
            selected: panel.nf("mode")
            onClicked: panel.fold("mode")
          }
          Fold {
            open: Settings.section === "mode"
            Repeater {
              model: panel.modes.length
              SettingsRow {
                required property int index
                readonly property var m: panel.modes[index]
                focused: panel.nf("mode:" + index)
                icon: m?.icon ?? ""
                title: m?.label ?? ""
                active: m === panel.mode
                hue: m?.hue ?? Theme.accentDim
                noteIcon: active ? "\u{f012c}" : ""
                onClicked: panel.setMode(m)
              }
            }
          }
        }

        // ── Wi-Fi · Bluetooth, and their lists ────────────────────────────
        Section {
          host: panel
          order: 1
          count: 4
          width: parent.width
          PanelRule {}
          PanelRow {
            icon: panel.ethernet ? "\u{f0200}" : !panel.wifiOn ? "\u{f092e}" : panel.wifiNow ? panel.wifiIcon(panel.wifiNow.signal) : "\u{f092f}"
            hue: Theme.hue.wifi
            on: panel.ethernet !== null || panel.wifiOn
            title: panel.ethernet ? "Ethernet" : "Wi-Fi"
            note: !Settings.wifiReady ? "checking…"
                : panel.ethernet ? panel.linkSpeed(panel.ethernet.speed) || "connected"
                : !panel.wifi.available ? "no Wi-Fi device"
                : !panel.wifi.powered ? "off"
                : Settings.busy !== "" ? "connecting…"
                : panel.wifiNow ? panel.wifiNow.name
                : panel.wifi.state === "connecting" ? "connecting…" : "not connected"
            opens: true
            unfolded: Settings.section === "wifi"
            iconActs: panel.ethernet === null && panel.wifi.available      // no switching a cable off
            selected: panel.nf("wifi")
            onClicked: panel.fold("wifi")
            onIconClicked: panel.wifiToggle()
          }

          // the Wi-Fi networks
          Fold {
            open: Settings.section === "wifi"
            title: (panel.ethernet ? "Wi-Fi" : "Networks") + (panel.wifi.scanning ? " · scanning…" : "")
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
                      x: 50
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
              x: 50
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

          PanelRow {
            icon: panel.btOn ? (panel.btConnected.length > 0 ? "\u{f00b1}" : "\u{f00af}") : "\u{f00b2}"
            hue: Theme.hue.bluetooth
            on: panel.btOn
            title: "Bluetooth"
            note: !panel.adapter ? "no adapter"
                : !panel.btOn ? "off"
                : panel.btConnected.length === 0 ? "on"
                : panel.btConnected.map(d => d.name + (d.batteryAvailable ? " · " + Math.round(d.battery * 100) + "%" : "")).join(", ")
            opens: true
            unfolded: Settings.section === "bluetooth"
            iconActs: panel.adapter !== null
            selected: panel.nf("bt")
            onClicked: panel.fold("bt")
            onIconClicked: panel.btToggle()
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

        // ── sliders ────────────────────────────────────────────────────────
        Section {
          host: panel
          order: 2
          count: 4
          width: parent.width
          PanelRule {}
          Slider {
            readonly property int pct: panel.sinkReady ? Math.round(panel.sink.audio.volume * 100) : 0
            icon: muted ? "\u{f075f}"
                : panel.isBluetooth(panel.sink) ? "\u{f02cb}"
                : pct >= 60 ? "\u{f057e}" : pct >= 25 ? "\u{f0580}" : "\u{f057f}"
            value: pct / 100
            muted: panel.sinkReady && panel.sink.audio.muted
            title: "Volume"
            hue: Theme.hue.volume
            opens: true
            unfolded: Settings.section === "output"
            selected: panel.nf("vol")
            onMoved: v => panel.setVolume(v)
            onIconClicked: panel.toggleMute()
            onClicked: panel.fold("vol")
          }

          // the outputs
          Fold {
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
            visible: panel.micShown
            readonly property bool off: panel.sourceReady && panel.source.audio.muted
            icon: off ? "\u{f036d}" : "\u{f036c}"
            value: panel.sourceReady ? panel.source.audio.volume : 0
            muted: off
            title: "Microphone"
            hue: Theme.hue.mic
            opens: true
            unfolded: Settings.section === "input"
            selected: panel.nf("mic")
            onMoved: v => panel.setMic(v)
            onIconClicked: panel.toggleMic()
            onClicked: panel.fold("mic")
          }

          // the microphones
          Fold {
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
            visible: Settings.brightness >= 0
            icon: Settings.brightness >= 66 ? "\u{f00e0}" : Settings.brightness >= 33 ? "\u{f00df}" : "\u{f00de}"
            iconActs: false
            value: Settings.brightness / 100
            title: "Brightness"
            hue: Theme.hue.brightness
            selected: panel.nf("bright")
            onMoved: v => Settings.setBrightness(v * 100)
            onDragged: down => Settings.dragging = down
          }

          // night light: how warm; the icon turns it on / off
          Slider {
            icon: "\u{f0594}"
            value: Toggles.nightWarmth
            muted: !Toggles.night
            label: Toggles.night ? Toggles.nightLevel + "K" : "off"
            title: "Night light"
            hue: Theme.hue.night
            selected: panel.nf("night")
            onMoved: v => Toggles.setNightWarmth(v)
            onIconClicked: Toggles.toggleNight()
          }
        }

        // ── Spotify ────────────────────────────────────────────────────────
        Section {
          host: panel
          order: 3
          count: 4
          width: parent.width
          visible: Media.active
          PanelRule {}
          MediaCard {
            id: media
            width: parent.width
            bars: panel.bars
            color: "transparent"
            focusIndex: panel.navId === "media" ? panel.navC : -1
          }
        }
      }
    }
  }
}
