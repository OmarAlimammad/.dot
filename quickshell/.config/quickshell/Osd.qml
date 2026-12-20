pragma Singleton
// Osd.qml — the on-screen display for volume, brightness and the toggles:
// bottom-center, 48px up, a yellow border, and a bar that fills to the value.
// Same look as the mako one it replaces ([app-name=osd] in mako's config).
//
// Shown by hypr/scripts/osd.sh through `qs ipc call osd popup <text> <value>`
// (value -1 = no bar). It stays up 1.2 s after the last call; a new call while
// it is up just updates it, so holding a volume key doesn't flicker.
// Opening and closing are animated by Hyprland, like every other layer.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Singleton {
  id: root

  property string text: ""
  property int value: -1
  property bool shown: false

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

  LazyLoader {
    active: root.shown

    PanelWindow {
      // The focused monitor (HDMI mirrors the laptop, so usually just one)
      screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
              ?? Quickshell.screens[0]

      anchors.bottom: true
      margins.bottom: 48
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay       // over fullscreen video too
      WlrLayershell.namespace: "quickshell-osd"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}                             // clicks go through

      // mako's padding (10 15) around the text, at least 260 wide
      implicitWidth: Math.max(260, label.implicitWidth + 2 * (15 + Theme.border))
      implicitHeight: label.implicitHeight + 2 * (10 + Theme.border)
      color: "transparent"

      Rectangle {
        anchors.fill: parent
        color: Theme.barBg

        // The value: bg2 filling from the left, behind the text
        Rectangle {
          x: Theme.border
          y: Theme.border
          height: parent.height - 2 * Theme.border
          width: root.value < 0 ? 0
               : (parent.width - 2 * Theme.border) * Math.min(root.value, 100) / 100
          color: Theme.bg2
          Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        Rectangle {
          anchors.fill: parent
          color: "transparent"
          border.width: Theme.border
          border.color: Theme.yellow
        }

        Text {
          id: label
          anchors.centerIn: parent
          text: root.text
          textFormat: Text.PlainText
          color: Theme.fg1
          font.family: "FiraCode Nerd Font"     // mako: FiraCode Nerd Font 10
          font.pointSize: 10
          font.bold: true
          renderType: Text.NativeRendering
        }
      }
    }
  }
}
