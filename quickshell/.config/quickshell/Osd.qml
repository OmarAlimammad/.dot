pragma Singleton
// Osd.qml — the on-screen display for volume, brightness and the toggles,
// bottom-center, 48px up (what it looks like: OsdCard.qml).
// While the screen is locked, the lock screen shows it instead (LockSurface.qml).
//
// Shown by hypr/scripts/osd.sh through `qs ipc call osd popup <text> <value>`
// (value -1 = no bar). It stays up 1.2 s after the last call; a new call while
// it is up just updates it, so holding a volume key doesn't flicker.
// It rises a little and grows as it comes, and turns around if a new value
// comes while it's leaving. The window keeps one size.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Singleton {
  id: root

  property string text: ""
  property int value: -1
  property bool shown: false

  // "<icon>  <text>": the scripts send both in one string
  readonly property bool split: /^[\uDB80-\uDBFF][\uDC00-\uDFFF]\s/.test(text)
  readonly property string glyph: split ? text.slice(0, 2) : ""
  readonly property string words: split ? text.slice(2).trim() : text

  // the feature's own colour, from its icon
  readonly property color hue: {
    const c = split ? text.codePointAt(0) : 0
    if ([0xf057e, 0xf057f, 0xf0580, 0xf075f].includes(c)) return value === 0 ? Theme.textMid : Theme.hue.volume
    if (c === 0xf036c) return Theme.hue.mic
    if (c === 0xf036d) return Theme.textMid
    if (c === 0xf00e0) return Theme.hue.brightness
    if (c === 0xf0176) return Theme.hue.caffeine
    if (c === 0xf009b) return Theme.hue.dnd
    if (c === 0xf0594) return Theme.hue.night
    return Theme.accentDim
  }

  function show(text, value) {
    root.text = text
    root.value = value
    shown = true
    hide.restart()
  }

  Timer {
    id: hide
    interval: 1200
    onTriggered: root.shown = false
  }

  readonly property Reveal reveal: Reveal { open: root.shown; waits: true }

  LazyLoader {
    active: root.reveal.alive

    PanelWindow {
      // The focused monitor (other screens mirror the laptop, so usually just one)
      screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
              ?? Quickshell.screens[0]

      anchors.bottom: true
      margins.bottom: 48 - Theme.rise
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay       // over fullscreen video too
      WlrLayershell.namespace: "quickshell-osd"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}                             // clicks go through

      implicitWidth: 520
      implicitHeight: card.implicitHeight + Theme.rise
      color: "transparent"

      FirstFrame { reveal: root.reveal }

      OsdCard {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.rise * (1 - root.reveal.progress)
        width: implicitWidth
        height: implicitHeight
        opacity: Math.min(1, root.reveal.progress * 1.5)
        scale: Theme.grow + (1 - Theme.grow) * root.reveal.progress
        transformOrigin: Item.Bottom
        layer.enabled: root.reveal.moving        // native text doesn't scale cleanly
        layer.smooth: true
      }
    }
  }
}
