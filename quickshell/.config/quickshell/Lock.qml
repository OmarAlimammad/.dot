pragma Singleton
pragma ComponentBehavior: Bound
// Lock.qml — the lock screen's state and the password check through PAM.
// The Wayland session lock itself (LockSurface.qml on every screen) is in
// shell.qml: quickshell only sets one up in the shell's own tree, never
// inside a singleton like this one.
//
//   qs ipc call lock lock      lock now. SUPER + Esc, hypridle and the settings
//                              panel run it through hypr/scripts/lock.sh, which
//                              falls back to hyprlock when quickshell is down.
//   qs ipc call lock preview   the same screen in an ordinary window, to try it
//                              out safely: the right password or Esc closes it.
//   qs ipc call lock locked    "true" / "false"
//
// The password goes to PAM's "login" service, as with hyprlock (its
// /etc/pam.d/hyprlock includes login), so faillock's lockout after too many
// wrong passwords applies here too; its message shows under the field.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pam

Singleton {
  id: root

  // shell.qml's session lock follows `wanted`; it clears it again when the
  // lock ends, whatever ended it.
  property bool wanted: false
  property bool previewing: false
  readonly property bool active: wanted || previewing

  // ── what the surfaces draw ───────────────────────────────────────────────
  property string buffer: ""             // the password being typed; only ever handed to PAM
  property bool checking: false           // PAM is looking at it
  property bool unlocking: false          // it was right: the screen fades out, then unlocks
  property int failures: 0                // wrong passwords since locking
  property string message: ""             // under the field: PAM's words, or ours
  property bool messageIsError: false
  property string layout: ""              // keyboard layout: "US", "AZ"
  property bool caps: false               // Caps Lock is on
  property date since: new Date()         // when it locked
  signal rejected()                       // a wrong password: the line shakes

  // The wallpaper on screen right now (awww), reread at every lock, so a
  // wallpaper you're trying out shows here too; the usual one otherwise.
  readonly property string defaultWallpaper: Quickshell.env("HOME") + "/.config/hypr/wallpaper.png"
  property string wallpaper: defaultWallpaper
  // The same path can get another picture in it, so the file's date is part
  // of the address: a new picture is a new address.
  property string wallpaperDate: ""
  readonly property string wallpaperUrl: wallpaperDate === "" ? ""
    : "file://" + wallpaper.split("/").map(encodeURIComponent).join("/") + "?" + wallpaperDate
  // Decoding it can take half a second, too long to start with when the screen
  // locks. This keeps it ready in memory: LockSurface.qml asks for exactly the
  // same (address, size, fillMode) and has it at once.
  readonly property size wallpaperSize: Qt.size(Quickshell.screens[0]?.width ?? 1920, Quickshell.screens[0]?.height ?? 1080)
  // how much bigger or smaller than on a 1080-line screen everything is drawn
  readonly property real scale: Math.max(0.75, Math.min(1.6, wallpaperSize.height / 1080))
  readonly property Image keepWallpaper: Image {
    source: root.wallpaperUrl
    sourceSize: root.wallpaperSize
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
  }
  // also called by set-wallpaper.sh (shell.qml, lock wallpaper): a file watch
  // doesn't notice when a link is pointed at another picture
  function rereadWallpaper() { readWallpaper.running = true }
  Process {
    id: readWallpaper
    running: true
    command: ["bash", "-c",
      'p=$(awww query | sed -n "s/.*image: //p" | head -n1); [ -f "$p" ] || p=$0; stat -Lc "%Y.%s %n" -- "$p"',
      root.defaultWallpaper]
    stdout: StdioCollector {
      // awww: ": eDP-1: 1920x1080, scale: 1, currently displaying: image: /path/to/file"
      // out of here: "<date>.<size> /path/to/file"
      onStreamFinished: {
        const m = text.match(/^(\S+) (.+)$/m)
        if (!m) return
        root.wallpaper = m[2]
        root.wallpaperDate = m[1]
      }
    }
  }

  function lock() {
    if (wanted) return
    previewing = false
    reset()
    wanted = true
  }

  function preview(on) {
    if (wanted) return
    if (on) reset()
    previewing = on
  }

  function reset() {
    if (pam.active) pam.abort()
    buffer = ""
    checking = false
    unlocking = false
    answered = false
    failures = 0
    message = ""
    messageIsError = false
    since = new Date()
    forget.stop()
    readLayout.running = true
    readWallpaper.running = true
    // nothing stays open behind the lock, to greet you after unlocking
    Menus.close()
    Share.cancel()
    Settings.open = false
    Notifs.panelOpen = false
    Cal.open = false
    Sys.open = false
  }

  // ── typing (LockSurface.qml's keys) ──────────────────────────────────────
  function type(text) {
    if (checking || unlocking) return
    if (messageIsError) { message = ""; messageIsError = false }
    buffer += text
  }

  function erase(all) {
    if (checking || unlocking) return
    if (all) { message = ""; messageIsError = false }
    buffer = all ? "" : buffer.slice(0, -1)
  }

  // "wrong" makes room for the date again; what PAM says stays until you type
  readonly property string wrong: "wrong password"
  Timer {
    id: forget
    interval: 4000
    onTriggered: if (root.message === root.wrong) { root.message = ""; root.messageIsError = false }
  }

  function submit() {
    if (checking || unlocking || buffer === "") return
    checking = true
    answered = false
    pamError = false
    message = ""
    messageIsError = false
    if (!pam.start()) finish(false, "Couldn't start the password check")
  }

  // ── PAM ──────────────────────────────────────────────────────────────────
  property bool answered: false           // the password was handed over this round
  property bool pamError: false           // PAM explained a failure itself (faillock)

  PamContext {
    id: pam
    // config: "login" is the default

    onPamMessage: {
      if (responseRequired) {
        if (!root.answered) {
          root.answered = true
          respond(root.buffer)
          return
        }
        // A second question (a new password, a one-time code): not
        // something this screen can answer.
        abort()
        root.finish(false, message !== "" ? message : "PAM asked for more than a password")
        return
      }
      if (message === "") return
      root.message = message
      root.messageIsError = messageIsError
      if (messageIsError) root.pamError = true
    }

    onCompleted: result => root.finish(result === PamResult.Success, "")
    onError: err => root.finish(false, "Password check failed: " + PamError.toString(err))
  }

  function finish(ok, why) {
    if (!checking) return                 // already handled (abort, then completed)
    checking = false
    answered = false
    buffer = ""
    if (ok) {
      unlocking = true
      message = ""
      messageIsError = false
      release.restart()
      return
    }
    failures++
    if (why !== "") { message = why; messageIsError = true }
    else if (!pamError) { message = wrong; messageIsError = true; forget.restart() }
    rejected()
  }

  // The surfaces fade out first (LockSurface.qml), then the lock goes.
  Timer {
    id: release
    interval: 350
    onTriggered: {
      root.wanted = false
      root.previewing = false
      root.unlocking = false
    }
  }

  // ── keyboard layout ──────────────────────────────────────────────────────
  // SUPER + Space doesn't reach Hyprland while locked, but the xkb toggle
  // behind it still switches, and Hyprland still says so.
  Process {
    id: readLayout
    command: ["bash", "-c",
      "hyprctl devices -j | jq -r '([.keyboards[] | select(.main) | (.layout | split(\",\"))[.active_layout_index]][0] // \"\"), any(.keyboards[]; .capsLock)'"]
    stdout: StdioCollector {
      onStreamFinished: {
        const l = text.split("\n")
        root.layout = l[0].trim().toUpperCase()
        root.caps = l[1] === "true"
      }
    }
  }
  // Caps Lock was pressed: ask Hyprland once it has noticed too
  function checkCaps() { capsCheck.restart() }
  Timer { id: capsCheck; interval: 80; onTriggered: readLayout.running = true }
  // a letter tells as well: a capital without Shift, or the other way round
  function sawLetter(text, shift) {
    const up = text.toUpperCase()
    if (text.toLowerCase() !== up) caps = (text === up) !== shift
  }

  Connections {
    target: Hyprland
    enabled: root.active
    function onRawEvent(event) {
      if (event.name === "activelayout") readLayout.running = true
    }
  }

  // ── the preview (the real lock is in shell.qml) ──────────────────────────
  LazyLoader {
    active: root.previewing

    PanelWindow {
      screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
              ?? Quickshell.screens[0]
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "quickshell-lock"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      color: Theme.bg0h

      LockSurface {
        anchors.fill: parent
        preview: true
      }
    }
  }
}
