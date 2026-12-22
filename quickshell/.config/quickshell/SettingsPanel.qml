// SettingsPanel.qml — every control in one place, dropping down in the
// top-right corner (state in Settings.qml):
//
//   battery and time left · the notifications button (the history)
//   power profile: saver | balanced | performance
//   [ Wi-Fi ▾ ] [ Bluetooth ▾ ]         ▾ unfolds the networks / devices
//   do not disturb · caffeine · night light · grayscale · layout
//   volume ▾ (the outputs) · microphone · brightness
//   Spotify: cover, track, controls, seek bar, cava bars behind
//   lock · suspend · log out · reboot · shut down (all but lock: click twice)
//
// Click outside or press Esc to close.
//
// Keyboard: ↑ ↓ (or j k, Tab) move between rows, ← → (h l) along a row and
// change a slider, Enter clicks what has the yellow outline. On the volume,
// Enter mutes and Space unfolds the outputs. The outline shows from the first
// arrow press.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Bluetooth

PanelWindow {
  id: panel

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]

  anchors { top: true; right: true }
  margins { top: 4; right: 4 }
  // Over a fullscreen window the bar is hidden but keeps its space (Bar.qml):
  // ignore that space and go up to the top, as when SUPER + B hides the bar.
  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  exclusionMode: fullscreen ? ExclusionMode.Ignore : ExclusionMode.Normal
  exclusiveZone: 0
  // and over the fullscreen window, like the menus
  WlrLayershell.layer: fullscreen ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.namespace: "quickshell-settings"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

  // The window keeps one height (the card grows and shrinks inside it):
  // resizing the surface every frame while a list unfolds made it jump.
  // Only the card takes clicks; the rest lets them through.
  implicitWidth: 400
  implicitHeight: (screen?.height ?? 1080) - Theme.barHeight - 8
  color: "transparent"
  mask: Region { item: box }

  HyprlandFocusGrab {
    active: true
    windows: [panel]
    onCleared: Settings.open = false
  }

  function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd]) }

  // ── audio ──────────────────────────────────────────────────────────────────
  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNode source: Pipewire.defaultAudioSource
  readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
  PwObjectTracker { objects: [panel.sink, panel.source].concat(panel.outputs) }

  readonly property bool sinkReady: sink?.ready ?? false
  readonly property bool sourceReady: (source?.ready ?? false) && source.audio !== null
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
  function wifiIcon(signal) {
    return signal >= 75 ? "\u{f0928}" : signal >= 50 ? "\u{f0925}"
         : signal >= 25 ? "\u{f0922}" : "\u{f091f}"
  }

  // ── Spotify ────────────────────────────────────────────────────────────────
  readonly property MprisPlayer player: Media.player
  readonly property bool playing: Media.playing
  function time(s) { return Media.time(s) }
  // Spotify only reports the position when asked
  Timer {
    running: panel.playing
    repeat: true
    interval: 1000
    onTriggered: panel.player.positionChanged()
  }

  // cava: bars to dance behind the track, only while it plays
  property var bars: []
  Process {
    running: panel.playing
    command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
    stdout: SplitParser {
      onRead: line => panel.bars = line.split(";").filter(v => v !== "").map(Number)
    }
    onRunningChanged: if (!running) panel.bars = []
  }

  // ── actions (the mouse and the keyboard both use these) ─────────────────────
  function openNotifs() { Notifs.panelOpen = true }      // closes this panel
  function wifiToggle() { if (wifi.available) Settings.setWifiPower(!wifi.powered) }
  function btToggle() { if (adapter) adapter.enabled = !adapter.enabled }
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

  readonly property var wifiButtons: [
    { label: "\u{f0450}  scan", act: () => Settings.scanWifi() },
    { label: "iwctl", act: () => { Settings.open = false
        Quickshell.execDetached(["ghostty", "--class=rice.floating", "-e", "iwctl"]) } },
  ]
  readonly property var btButtons: [
    { label: adapter?.discovering ? "stop" : "\u{f0450}  search",
      act: () => { if (adapter && btOn) adapter.discovering = !adapter.discovering } },
    { label: "blueman", act: () => { Settings.open = false; Quickshell.execDetached(["blueman-manager"]) } },
  ]
  readonly property var outButtons: [
    { label: "pavucontrol", act: () => { Settings.open = false; Quickshell.execDetached(["pavucontrol"]) } },
  ]
  readonly property var toggleActs: [
    () => Notifs.toggleDnd(), () => Toggles.toggleCaffeine(), () => Toggles.toggleNight(),
    () => Toggles.toggleGrayscale(), () => Toggles.toggleLayout(),
  ]
  readonly property var mediaButtons: [
    { icon: "\u{f04ae}", act: () => player.previous() },
    { icon: playing ? "\u{f03e4}" : "\u{f040a}", act: () => player.togglePlaying(), big: true },
    { icon: "\u{f04ad}", act: () => player.next() },
  ]
  readonly property var powerItems: [
    { key: "lock", icon: "\u{f033e}", title: "Lock", cmd: "~/.config/hypr/scripts/lock.sh", confirm: false },
    { key: "suspend", icon: "\u{f04b2}", title: "Suspend", cmd: "systemctl suspend", confirm: true },
    { key: "logout", icon: "\u{f0343}", title: "Log out", cmd: 'loginctl terminate-user "$USER"', confirm: true },
    { key: "reboot", icon: "\u{f0709}", title: "Reboot", cmd: "systemctl reboot", confirm: true },
    { key: "shutdown", icon: "\u{f0425}", title: "Shut down", cmd: "systemctl poweroff", confirm: true },
  ]

  // what the unfolded lists show (the keyboard walks these)
  readonly property var shownNets: wifiOn && Settings.section === "wifi" ? (wifi.networks ?? []).slice(0, 8) : []
  readonly property var shownDevs: btOn && Settings.section === "bluetooth" ? btDevices.slice(0, 8) : []
  readonly property var shownOuts: Settings.section === "output" ? outputs : []

  // ── keyboard ───────────────────────────────────────────────────────────────
  // The rows top to bottom, each with how many stops it has. The outline is
  // on (navId, navC); navId "" = not shown yet.
  readonly property var navRows: {
    const r = [{ id: "notif", n: 1 }, { id: "profile", n: profiles.items.length }, { id: "net", n: 4 }]
    if (Settings.section === "wifi") {
      r.push({ id: "wifibtn", n: wifiButtons.length })
      shownNets.forEach((x, i) => r.push({ id: "wifi:" + i, n: x.connected || x.known ? 2 : 1 }))
    }
    if (Settings.section === "bluetooth") {
      r.push({ id: "btbtn", n: btButtons.length })
      shownDevs.forEach((d, i) => r.push({ id: "bt:" + i, n: d.connected || d.paired ? 2 : 1 }))
    }
    r.push({ id: "toggles", n: 5 }, { id: "vol", n: 1, slider: true })
    if (Settings.section === "output") {
      r.push({ id: "outbtn", n: outButtons.length })
      shownOuts.forEach((o, i) => r.push({ id: "out:" + i, n: 1 }))
    }
    if (sourceReady) r.push({ id: "mic", n: 1, slider: true })
    if (Settings.brightness >= 0) r.push({ id: "bright", n: 1, slider: true })
    if (media.visible) r.push({ id: "media", n: 3 })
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
    else navC = Math.max(0, Math.min(row.n - 1, navC + d))
  }
  function activate(space) {
    const id = navId, c = navC
    const at = (list, prefix) => list[parseInt(id.slice(prefix.length))]
    if (id === "notif") openNotifs()
    else if (id === "profile") PowerProfiles.profile = profiles.items[c].p
    else if (id === "net") [wifiToggle, () => Settings.unfold("wifi"), btToggle, () => Settings.unfold("bluetooth")][c]()
    else if (id === "wifibtn") wifiButtons[c].act()
    else if (id === "btbtn") btButtons[c].act()
    else if (id === "outbtn") outButtons[c].act()
    else if (id.startsWith("wifi:")) { const n = at(shownNets, "wifi:"); if (n) c === 0 ? Settings.connect(n) : netAction(n) }
    else if (id.startsWith("bt:")) { const d = at(shownDevs, "bt:"); if (d) c === 0 ? devClick(d) : devAction(d) }
    else if (id.startsWith("out:")) { const o = at(shownOuts, "out:"); if (o) Pipewire.preferredDefaultAudioSink = o }
    else if (id === "toggles") toggleActs[c]()
    else if (id === "vol") space ? Settings.unfold("output") : toggleMute()
    else if (id === "mic") toggleMic()
    else if (id === "media") mediaButtons[c].act()
    else if (id === "power") Settings.power(powerItems[c].key, powerItems[c].cmd, powerItems[c].confirm)
  }

  // the password box gives the keys back when it goes away
  Connections {
    target: Settings
    function onAskingChanged() { if (Settings.asking === "") box.forceActiveFocus() }
  }

  // ───────────────────────────────────────────────────────────────────────────
  Rectangle {
    id: box
    width: parent.width
    height: col.implicitHeight + 32
    color: Theme.barBg
    border.width: Theme.border
    border.color: Theme.bg1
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
        const p = powerRow.mapFromItem(box, mouse.x, mouse.y)
        const tile = powerRow.childAt(p.x, p.y)
        if (!tile || !tile.asking) Settings.confirming = ""
      }
    }

    // accent line along the top, like the tooltips
    Rectangle { width: parent.width; height: Theme.border; color: Theme.yellow }

    opacity: 0
    transform: Translate { id: slide; y: -8 }
    Component.onCompleted: { opacity = 1; slide.y = 0 }
    Behavior on opacity { NumberAnimation { duration: 160 } }

    Column {
      id: col
      x: 14
      y: 16
      width: parent.width - 28
      spacing: 12

      // ── battery ──────────────────────────────────────────────────────────
      Item {
        width: parent.width
        height: 40

        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 12
          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Power.icon
            color: Power.critical ? Theme.redB : Power.warning ? Theme.yellowB : Theme.blueB
            font.family: Theme.font
            font.pixelSize: Theme.display
            renderType: Text.NativeRendering
          }
          Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
              text: panel.capacity + "%"
              color: Theme.fg0
              font.family: Theme.font
              font.pixelSize: Theme.iconSm
              font.bold: true
              renderType: Text.NativeRendering
            }
            Text {
              text: panel.charging
                    ? "charging" + (panel.bat.timeToFull > 0 ? " · full in " + panel.duration(panel.bat.timeToFull) : "")
                  : panel.full ? "full"
                  : panel.plugged ? "plugged in"
                  : (panel.bat?.timeToEmpty > 0 ? panel.duration(panel.bat.timeToEmpty) + " left" : "on battery")
                    + (panel.bat?.changeRate > 0 ? " · " + panel.bat.changeRate.toFixed(1) + " W" : "")
              color: Theme.gray
              font.family: Theme.font
              font.pixelSize: Theme.textSm
              renderType: Text.NativeRendering
            }
          }
        }

        // the notifications: the bell, how many, and the history on click
        Rectangle {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: notifRow.implicitWidth + 22
          height: 34
          color: nm.containsMouse ? Theme.bg2 : Theme.bg1
          border.width: panel.nf("notif") ? 2 : 0
          border.color: Theme.yellowB
          Row {
            id: notifRow
            anchors.centerIn: parent
            spacing: 7
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
              color: Notifs.dnd ? Theme.orangeB : Notifs.history.length > 0 ? Theme.fg1 : Theme.fg4
              font.family: Theme.font
              font.pixelSize: Theme.iconSm
              renderType: Text.NativeRendering
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: Notifs.history.length > 0 ? Notifs.history.length : "none"
              color: Notifs.history.length > 0 ? Theme.fg1 : Theme.gray
              font.family: Theme.font
              font.pixelSize: Theme.textSm
              font.bold: Notifs.history.length > 0
              renderType: Text.NativeRendering
            }
          }
          MouseArea {
            id: nm
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: panel.openNotifs()
          }
        }
      }

      // ── power profile ────────────────────────────────────────────────────
      Row {
        id: profiles
        width: parent.width
        spacing: 4
        readonly property var items: [
          { p: PowerProfile.PowerSaver, icon: "\u{f032a}", label: "saver", color: Theme.greenB },
          { p: PowerProfile.Balanced, icon: "\u{f05d1}", label: "balanced", color: Theme.blueB },
        ].concat(PowerProfiles.hasPerformanceProfile
          ? [{ p: PowerProfile.Performance, icon: "\u{f04c5}", label: "performance", color: Theme.orangeB }] : [])
        Repeater {
          model: profiles.items
          Rectangle {
            required property var modelData
            required property int index
            readonly property bool on: PowerProfiles.profile === modelData.p
            width: (profiles.width - (profiles.items.length - 1) * profiles.spacing) / profiles.items.length
            height: 30
            color: on ? Theme.bg2 : pm.containsMouse ? Theme.bg2 : Theme.bg1
            border.width: panel.nf("profile", index) ? 2 : 0
            border.color: Theme.yellowB
            Rectangle {
              anchors.bottom: parent.bottom
              width: parent.width
              height: 2
              color: modelData.color
              visible: parent.on
            }
            Row {
              anchors.centerIn: parent
              spacing: 6
              Text {
                text: modelData.icon
                color: parent.parent.on ? modelData.color : Theme.fg4
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                renderType: Text.NativeRendering
              }
              Text {
                text: modelData.label
                color: parent.parent.on ? Theme.fg0 : Theme.gray
                font.family: Theme.font
                font.pixelSize: Theme.textSm
                font.bold: parent.parent.on
                renderType: Text.NativeRendering
              }
            }
            MouseArea {
              id: pm
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: PowerProfiles.profile = modelData.p
            }
          }
        }
      }

      // ── Wi-Fi · Bluetooth, and their lists ──────────────────────────────
      // (one column without spacing: a list brings its own gap, which
      // slides open with it instead of appearing at once)
      Column {
        width: parent.width
        // ── Wi-Fi · Bluetooth ────────────────────────────────────────────────
        Row {
          width: parent.width
          spacing: 8
          Tile {
            wide: true
            width: (parent.width - parent.spacing) / 2
            on: panel.wifiOn
            accent: Theme.greenB
            icon: !panel.wifiOn ? "\u{f092e}" : panel.wifiNow ? panel.wifiIcon(panel.wifiNow.signal) : "\u{f092f}"
            title: "Wi-Fi"
            sub: !panel.wifi.available ? "no Wi-Fi device"
               : !panel.wifi.powered ? "off"
               : Settings.busy !== "" ? "connecting…"
               : panel.wifiNow ? panel.wifiNow.name
               : panel.wifi.state === "connecting" ? "connecting…" : "not connected"
            unfolded: Settings.section === "wifi"
            focused: panel.nf("net", 0)
            chevFocused: panel.nf("net", 1)
            onClicked: panel.wifiToggle()
            onChevronClicked: Settings.unfold("wifi")
          }
          Tile {
            wide: true
            width: (parent.width - parent.spacing) / 2
            on: panel.btOn
            accent: Theme.blueB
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
          title: panel.wifi.scanning ? "Networks · scanning…" : "Networks"
          buttons: panel.wifiButtons
          focusIndex: panel.navId === "wifibtn" ? panel.navC : -1
          error: Settings.error
          empty: !panel.wifiOn ? "Wi-Fi is off" : (panel.wifi.networks ?? []).length === 0 ? "No networks found" : ""

          Repeater {
            model: panel.wifiOn ? (panel.wifi.networks ?? []).slice(0, 8) : []
            Column {
              id: netItem
              required property var modelData
              required property int index
              width: parent.width
              SettingsRow {
                focused: panel.nf("wifi:" + netItem.index, 0)
                actionFocused: panel.nf("wifi:" + netItem.index, 1)
                icon: panel.wifiIcon(modelData.signal)
                title: modelData.name
                active: modelData.connected
                accent: Theme.greenB
                note: modelData.connected ? "connected"
                    : Settings.busy === modelData.name ? "connecting…"
                    : modelData.known ? "saved"
                    : modelData.type === "open" ? "open" : "\u{f033e}"
                action: modelData.connected ? "disconnect" : modelData.known ? "forget" : ""
                onClicked: Settings.connect(modelData)
                onActionClicked: panel.netAction(modelData)
              }
              // the password, for a network iwd doesn't know yet
              Rectangle {
                visible: Settings.asking === modelData.name
                width: parent.width
                height: visible ? 36 : 0
                color: "transparent"
                Rectangle {
                  x: 40
                  width: parent.width - 48
                  height: 28
                  anchors.verticalCenter: parent.verticalCenter
                  color: Theme.bg1
                  border.width: 1
                  border.color: pass.activeFocus ? Theme.yellow : Theme.bg3
                  TextInput {
                    id: pass
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    color: Theme.fg1
                    font.family: Theme.font
                    font.pixelSize: Theme.textMd
                    clip: true
                    text: Settings.password
                    onTextEdited: Settings.password = text
                    onAccepted: Settings.connect(modelData)
                    Keys.onEscapePressed: Settings.asking = ""
                    onVisibleChanged: if (visible) forceActiveFocus()
                    Text {
                      visible: pass.text === ""
                      anchors.verticalCenter: parent.verticalCenter
                      text: "Password, then Enter"
                      color: Theme.bg4
                      font: pass.font
                    }
                  }
                }
              }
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
               : panel.btDevices.length === 0 ? "No devices yet: search to find some" : ""

          Repeater {
            model: panel.btOn ? panel.btDevices.slice(0, 8) : []
            SettingsRow {
              required property BluetoothDevice modelData
              required property int index
              focused: panel.nf("bt:" + index, 0)
              actionFocused: panel.nf("bt:" + index, 1)
              icon: panel.btIcon(modelData)
              title: modelData.name || modelData.address
              active: modelData.connected
              accent: Theme.blueB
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

      // ── toggles ──────────────────────────────────────────────────────────
      Row {
        id: toggles
        width: parent.width
        spacing: 6
        readonly property real tileWidth: (width - 4 * spacing) / 5
        Tile {
          width: toggles.tileWidth
          icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
          title: "Quiet"
          focused: panel.nf("toggles", 0)
          on: Notifs.dnd
          accent: Theme.orangeB
          onClicked: Notifs.toggleDnd()
        }
        Tile {
          width: toggles.tileWidth
          icon: "\u{f0f4}"
          title: "Caffeine"
          focused: panel.nf("toggles", 1)
          on: Toggles.caffeine
          accent: Theme.yellowB
          onClicked: Toggles.toggleCaffeine()
        }
        Tile {
          width: toggles.tileWidth
          icon: "\u{f0594}"
          title: "Night"
          focused: panel.nf("toggles", 2)
          on: Toggles.night
          accent: Theme.purpleB
          onClicked: Toggles.toggleNight()
        }
        Tile {
          width: toggles.tileWidth
          icon: "\u{f0301}"
          title: "Gray"
          focused: panel.nf("toggles", 3)
          on: Toggles.grayscale
          accent: Theme.fg1
          onClicked: Toggles.toggleGrayscale()
        }
        Tile {
          width: toggles.tileWidth
          icon: Toggles.layout === "scrolling" ? "\u{f056c}" : "\u{f0574}"
          title: Toggles.layout === "scrolling" ? "Scrolling" : "Dwindle"
          focused: panel.nf("toggles", 4)
          on: true
          accent: Theme.aquaB
          onClicked: Toggles.toggleLayout()
        }
      }

      // ── sliders ──────────────────────────────────────────────────────────
      Column {
        width: parent.width
        spacing: 4

        Column {
          width: parent.width
          Slider {
            width: parent.width
            readonly property int pct: panel.sinkReady ? Math.round(panel.sink.audio.volume * 100) : 0
            icon: muted ? "\u{f075f}"
                : panel.isBluetooth(panel.sink) ? "\u{f02cb}"
                : pct >= 60 ? "\u{f057e}" : pct >= 25 ? "\u{f0580}" : "\u{f057f}"
            value: pct / 100
            muted: panel.sinkReady && panel.sink.audio.muted
            accent: Theme.yellow
            chevron: true
            unfolded: Settings.section === "output"
            focused: panel.nf("vol")
            onMoved: v => panel.setVolume(v)
            onIconClicked: panel.toggleMute()
            onChevronClicked: Settings.unfold("output")
          }

          // the outputs
          Fold {
            gap: 4
            open: Settings.section === "output"
            title: "Output"
            buttons: panel.outButtons
            focusIndex: panel.navId === "outbtn" ? panel.navC : -1
            Repeater {
              model: panel.outputs
              SettingsRow {
                required property PwNode modelData
                required property int index
                focused: panel.nf("out:" + index)
                icon: panel.isBluetooth(modelData) ? "\u{f02cb}" : "\u{f04c3}"
                title: modelData.nickname || modelData.description || modelData.name
                active: modelData === panel.sink
                accent: Theme.yellowB
                note: active ? "\u{f012c}" : ""
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
              }
            }
          }
        }

        Slider {
          width: parent.width
          visible: panel.sourceReady
          readonly property bool off: panel.sourceReady && panel.source.audio.muted
          icon: off ? "\u{f036d}" : "\u{f036c}"
          value: panel.sourceReady ? panel.source.audio.volume : 0
          muted: off
          accent: Theme.aquaB
          focused: panel.nf("mic")
          onMoved: v => panel.setMic(v)
          onIconClicked: panel.toggleMic()
        }

        Slider {
          width: parent.width
          visible: Settings.brightness >= 0
          icon: Settings.brightness >= 66 ? "\u{f00e0}" : Settings.brightness >= 33 ? "\u{f00df}" : "\u{f00de}"
          value: Settings.brightness / 100
          accent: Theme.orangeB
          focused: panel.nf("bright")
          onMoved: v => Settings.setBrightness(v * 100)
          onDragged: down => Settings.dragging = down
        }
      }

      // ── Spotify ──────────────────────────────────────────────────────────
      Rectangle {
        id: media
        visible: panel.player !== null && (panel.player.trackTitle ?? "") !== ""
        width: parent.width
        height: 92
        color: Theme.bg1
        clip: true

        // cava behind everything
        Row {
          anchors.bottom: parent.bottom
          anchors.right: parent.right
          width: parent.width - 92
          height: parent.height
          spacing: 2
          Repeater {
            model: panel.bars.length
            Rectangle {
              required property int index
              anchors.bottom: parent.bottom
              width: (media.width - 92 - (panel.bars.length - 1) * 2) / panel.bars.length
              height: Math.max(2, (panel.bars[index] ?? 0) / 100 * media.height * 0.7)
              color: Theme.orange
              opacity: 0.13
            }
          }
        }

        // the cover
        Rectangle {
          id: cover
          x: 10
          anchors.verticalCenter: parent.verticalCenter
          width: 72
          height: 72
          color: Theme.bg2
          Text {
            anchors.centerIn: parent
            visible: art.status !== Image.Ready
            text: "\u{f075a}"
            color: Theme.bg4
            font.family: Theme.font
            font.pixelSize: Theme.display
            renderType: Text.NativeRendering
          }
          Image {
            id: art
            anchors.fill: parent
            source: panel.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 144
            sourceSize.height: 144
          }
        }

        Column {
          anchors.left: cover.right
          anchors.leftMargin: 12
          anchors.right: parent.right
          anchors.rightMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Text {
            width: parent.width
            text: panel.player?.trackTitle ?? ""
            elide: Text.ElideRight
            color: Theme.fg0
            font.family: Theme.font
            font.pixelSize: Theme.textMd
            font.bold: true
            renderType: Text.NativeRendering
          }
          Text {
            width: parent.width
            text: panel.player?.trackArtist ?? ""
            elide: Text.ElideRight
            color: Theme.fg4
            font.family: Theme.font
            font.pixelSize: Theme.textSm
            renderType: Text.NativeRendering
          }

          Item {
            width: parent.width
            height: 32
            Row {
              anchors.verticalCenter: parent.verticalCenter
              x: -6
              spacing: 2
              Repeater {
                model: panel.mediaButtons
                Rectangle {
                  required property var modelData
                  required property int index
                  width: 30
                  height: 28
                  color: cm.containsMouse ? Theme.bg3 : "transparent"
                  border.width: panel.nf("media", index) ? 2 : 0
                  border.color: Theme.yellowB
                  Text {
                    anchors.centerIn: parent
                    text: modelData.icon
                    color: modelData.big ? Theme.orangeB : Theme.fg1
                    font.family: Theme.font
                    font.pixelSize: modelData.big ? Theme.iconLg : Theme.iconSm
                    renderType: Text.NativeRendering
                  }
                  MouseArea {
                    id: cm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.act()
                  }
                }
              }
            }
            Text {
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              visible: (panel.player?.length ?? 0) > 0
              text: panel.time(panel.player?.position ?? 0) + " / " + panel.time(panel.player?.length ?? 0)
              color: Theme.gray
              font.family: Theme.font
              font.pixelSize: Theme.textXs
              renderType: Text.NativeRendering
            }
          }
        }

        // the seek bar along the bottom: click to jump
        Item {
          anchors.bottom: parent.bottom
          width: parent.width
          height: 8
          Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: seek.containsMouse ? 4 : 2
            color: Theme.bg2
            Rectangle {
              width: (panel.player?.length ?? 0) > 0
                     ? Math.min(1, panel.player.position / panel.player.length) * parent.width : 0
              height: parent.height
              color: Theme.orangeB
            }
          }
          MouseArea {
            id: seek
            anchors.fill: parent
            hoverEnabled: true
            enabled: panel.player?.canSeek ?? false
            cursorShape: Qt.PointingHandCursor
            onClicked: e => panel.player.position = e.x / width * panel.player.length
          }
        }
      }

      // ── power ────────────────────────────────────────────────────────────
      Row {
        id: powerRow
        width: parent.width
        spacing: 6
        readonly property real tileWidth: (width - 4 * spacing) / 5
        Repeater {
          model: panel.powerItems
          Tile {
            required property var modelData
            required property int index
            readonly property bool asking: Settings.confirming === modelData.key
            width: powerRow.tileWidth
            focused: panel.nf("power", index)
            icon: modelData.icon
            title: asking ? "Sure?" : modelData.title
            on: asking
            accent: Theme.redB
            onClicked: Settings.power(modelData.key, modelData.cmd, modelData.confirm)
          }
        }
      }
    }
  }
}
