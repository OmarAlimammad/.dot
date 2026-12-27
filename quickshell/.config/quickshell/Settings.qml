pragma Singleton
// Settings.qml — the state behind the settings panel (SettingsPanel.qml):
// whether it's open, which list is unfolded, brightness and Wi-Fi. Audio,
// Bluetooth, battery and media come straight from quickshell's services in the
// panel itself; the toggles live in Toggles.qml and Notifs.qml.
//
// Open it from the volume / battery numbers in the bar, or
// `qs ipc call settings toggle`.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property bool open: false
  property string section: ""        // the unfolded list: "wifi", "bluetooth", "output", "input" or ""

  function toggle(sec) {
    if (open && (sec ?? "") === section) { open = false; return }
    open = true
    section = sec ?? ""
  }
  function unfold(sec) { section = section === sec ? "" : sec }

  // ── power: everything but Lock asks for a second click ──────────────────
  // (the menu shows these too: Menus.qml)
  readonly property var powerItems: [
    { key: "lock", icon: "\u{f033e}", title: "Lock", cmd: "~/.config/hypr/scripts/lock.sh", confirm: false },
    { key: "suspend", icon: "\u{f04b2}", title: "Suspend", cmd: "systemctl suspend", confirm: true },
    { key: "logout", icon: "\u{f0343}", title: "Log out", cmd: 'loginctl terminate-user "$USER"', confirm: true },
    { key: "reboot", icon: "\u{f0709}", title: "Reboot", cmd: "systemctl reboot", confirm: true },
    { key: "shutdown", icon: "\u{f0425}", title: "Shut down", cmd: "systemctl poweroff", confirm: true },
  ]
  property string confirming: ""      // the button waiting for its second click
  function power(key, cmd, confirm) {
    if (confirm && confirming !== key) { confirming = key; confirmTimeout.restart(); return }
    confirming = ""
    open = false
    Quickshell.execDetached(["bash", "-c", cmd])
  }
  Timer { id: confirmTimeout; interval: 4000; onTriggered: root.confirming = "" }

  onOpenChanged: {
    confirming = ""
    if (!open) { section = ""; password = ""; asking = ""; closeHidden(); return }
    Notifs.panelOpen = false
    Menus.close()
    readBrightness()
    refreshWifi()
    Toggles.refresh()
  }
  onSectionChanged: {
    asking = ""; password = ""; closeHidden()
    if (section === "wifi") scanWifi()
  }

  // One or the other: opening the notifications closes this.
  Connections {
    target: Notifs
    function onPanelOpenChanged() { if (Notifs.panelOpen) root.open = false }
  }

  // ── brightness (brightnessctl) ─────────────────────────────────────────────
  property int brightness: -1         // %, -1 = no backlight

  function readBrightness() { if (!brightRead.running) brightRead.running = true }
  Process {
    id: brightRead
    command: ["brightnessctl", "-m"]
    stdout: StdioCollector {
      onStreamFinished: {
        // intel_backlight,backlight,400,100%,400
        const f = text.trim().split(",")
        if (f.length >= 4 && !root.dragging) root.brightness = parseInt(f[3])
      }
    }
  }

  // Dragging sends a value at most every 40 ms; the last one always goes.
  property bool dragging: false
  property int pendingBrightness: -1
  function setBrightness(v) {
    v = Math.max(1, Math.min(100, Math.round(v)))
    brightness = v
    pendingBrightness = v
    if (!brightSet.running) sendBrightness()
  }
  function sendBrightness() {
    if (pendingBrightness < 0) return
    brightSet.command = ["brightnessctl", "-q", "set", pendingBrightness + "%"]
    pendingBrightness = -1
    brightSet.running = true
  }
  Process {
    id: brightSet
    onExited: root.sendBrightness()
  }

  // ── Wi-Fi, and the cable (scripts/wifi.sh, iwd) ────────────────────────────
  property var wifi: ({ available: false, networks: [] })
  property string busy: ""            // the network being connected to
  property string error: ""
  property string asking: ""          // the network asking for its password
  property string password: ""
  // a hidden network: it isn't in the list, so you type its name too
  property bool hiddenOpen: false
  property string hiddenName: ""
  property bool hiddenBusy: false

  readonly property string wifiScript: Quickshell.shellPath("scripts/wifi.sh")

  // Not while a password is being typed: the list would be rebuilt under it.
  function refreshWifi() { if (!wifiRead.running && asking === "") wifiRead.running = true }
  property string wifiText: ""        // the last status, to spot changes
  readonly property bool wifiReady: wifiText !== ""   // false until the first answer
  function scanWifi() { Quickshell.execDetached([wifiScript, "scan"]); scanRefresh.restart() }

  Process {
    id: wifiRead
    command: [root.wifiScript, "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        // only when something changed: a new list rebuilds the rows
        if (text === root.wifiText) return
        try { root.wifi = JSON.parse(text); root.wifiText = text } catch (e) {}
      }
    }
  }

  // While open: every 3 s (a connection changing, a scan finishing).
  Timer {
    running: root.open
    repeat: true
    interval: 3000
    onTriggered: { root.refreshWifi(); root.readBrightness() }
  }
  // A scan takes a few seconds: look again then.
  Timer { id: scanRefresh; interval: 3500; onTriggered: root.refreshWifi() }

  function wifiDo(args, name, passphrase) {
    if (wifiAct.running) return
    busy = name ?? ""
    error = ""
    // The passphrase goes in the environment (only you can read it), never
    // on a command line, which every user can see in `ps` (wifi-connect.py).
    wifiAct.environment = passphrase ? { WIFI_PASSPHRASE: passphrase } : {}
    wifiAct.command = [wifiScript].concat(args)
    wifiAct.running = true
  }
  function connect(net) {
    if (net.connected) return
    // a secured network iwd doesn't know: ask for the password first
    if (!net.known && net.type !== "open" && asking !== net.name) {
      closeHidden()
      asking = net.name
      password = ""
      return
    }
    const passphrase = asking === net.name ? password : ""
    asking = ""
    password = ""
    wifiDo(["connect", net.name], net.name, passphrase)
  }
  function openHidden() { asking = ""; password = ""; error = ""; hiddenOpen = true }
  function closeHidden() { hiddenOpen = false; hiddenName = ""; password = "" }
  function connectHidden() {
    if (hiddenName === "" || wifiAct.running) return
    const passphrase = password         // empty = an open network
    hiddenOpen = false
    password = ""
    hiddenBusy = true
    wifiDo(["hidden", hiddenName], hiddenName, passphrase)
  }
  function disconnect() { wifiDo(["disconnect"], "") }
  function forget(net) { wifiDo(["forget", net.name], "") }
  function setWifiPower(on) { wifiDo(["power", on ? "on" : "off"], "") }

  Process {
    id: wifiAct
    stdout: StdioCollector { id: wifiOut }
    onExited: code => {
      if (code !== 0) {
        const msg = wifiOut.text.trim().split("\n").filter(l => l.trim() !== "").pop() ?? ""
        root.error = (root.busy !== "" ? root.busy + ": " : "") + (msg || "failed")
      }
      // a wrong name or password: the boxes come back, with the name still there
      if (root.hiddenBusy) {
        root.hiddenBusy = false
        if (code === 0) root.hiddenName = ""
        else if (root.section === "wifi" && root.asking === "" && root.hiddenName !== "") root.hiddenOpen = true
      }
      root.busy = ""
      root.refreshWifi()
    }
  }
}
