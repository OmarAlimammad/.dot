// Controls.qml — the gear and its drawer. Hover the gear and the toggles slide
// out to its left (dnd, caffeine, night light, grayscale, layout); they slide
// back when the mouse leaves. Off = dim, on = colour. The gear turns yellow
// while anything is on, so a forgotten toggle shows. Same as SUPER + S.

import QtQuick
import Quickshell

Row {
  id: root

  function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd]) }
  readonly property string s: Toggles.scripts
  function onOff(b) { return b ? "on" : "off" }

  HoverHandler { id: hover }

  // The drawer: clipped, its width slides between 0 and the toggles' width.
  Item {
    id: drawer
    height: Theme.barHeight - Theme.border
    width: hover.hovered ? toggles.implicitWidth : 0
    clip: true
    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    Row {
      id: toggles
      anchors.right: parent.right
      height: parent.height
      opacity: hover.hovered ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: 200 } }

      Module {
        text: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
        color: Notifs.dnd ? Theme.orangeB : Theme.bg4
        textOpacity: Notifs.dnd ? 1 : Theme.dim
        tipAccent: Theme.orangeB
        tipIcon: text
        tipTitle: "Do not disturb · " + root.onOff(Notifs.dnd)
        tip: Notifs.dnd ? "Notifications are kept quiet\n(critical ones still show)"
                        : "Notifications pop up"
        tipHint: "click  toggle  ·  right-click  history"
        onClicked: Notifs.toggleDnd()
        onRightClicked: Notifs.panelOpen = !Notifs.panelOpen
      }

      Module {
        text: "\u{f0f4}"
        color: Toggles.caffeine ? Theme.yellowB : Theme.bg4
        textOpacity: Toggles.caffeine ? 1 : Theme.dim
        tipAccent: Theme.yellowB
        tipIcon: text
        tipTitle: "Caffeine · " + root.onOff(Toggles.caffeine)
        tip: Toggles.caffeine ? "The screen won't dim, lock or sleep" : "Dims at 2 min, locks at 3"
        tipHint: "click  toggle"
        onClicked: root.run(root.s + "caffeine.sh --toggle")
      }

      Module {
        text: "\u{f0594}"
        color: Toggles.night ? Theme.purpleB : Theme.bg4
        textOpacity: Toggles.night ? 1 : Theme.dim
        tipAccent: Theme.purpleB
        tipIcon: text
        tipTitle: "Night light · " + root.onOff(Toggles.night)
        tip: Toggles.night ? "Warm screen, 3500K" : "Normal colours"
        tipHint: "click  toggle"
        onClicked: root.run(root.s + "sunset.sh")
      }

      Module {
        text: "\u{f0301}"
        color: Toggles.grayscale ? Theme.fg1 : Theme.bg4
        textOpacity: Toggles.grayscale ? 1 : Theme.dim
        tipAccent: Theme.fg1
        tipIcon: text
        tipTitle: "Grayscale · " + root.onOff(Toggles.grayscale)
        tip: Toggles.grayscale ? "The whole screen in gray" : "Normal colours"
        tipHint: "click  toggle"
        onClicked: root.run(root.s + "grayscale.sh")
      }

      Module {
        text: Toggles.layout === "scrolling" ? "\u{f056c}" : "\u{f0574}"
        color: Theme.aquaB
        tipIcon: text
        tipTitle: "Layout · " + Toggles.layout
        tip: Toggles.layout === "scrolling" ? "Windows side by side on a tape"
                                            : "Windows split the screen"
        tipHint: "click  switch"
        onClicked: {
          Quickshell.execDetached(["hyprctl", "eval", "toggle_layout()"])
          layoutRefresh.restart()
        }
        Timer { id: layoutRefresh; interval: 150; onTriggered: Toggles.refresh() }
      }
    }
  }

  Module {
    id: gear
    readonly property bool any: Toggles.on.length > 0 || Notifs.dnd
    text: "\u{f0493}"
    color: any ? Theme.yellowB : Theme.fg4
    tipAccent: Theme.yellowB
    tipIcon: text
    tipTitle: "Controls"
    tipRows: [
      ["Do not disturb", root.onOff(Notifs.dnd)],
      ["Caffeine", root.onOff(Toggles.caffeine)],
      ["Night light", root.onOff(Toggles.night)],
      ["Grayscale", root.onOff(Toggles.grayscale)],
      ["Layout", Toggles.layout],
    ]
    tipHint: "click  menu (SUPER + S)"
    onClicked: root.run("pkill -x rofi || " + root.s + "toggles.sh")

    textOpacity: 0                 // drawn below, so it can turn

    // The cog turns 60° as the drawer opens and back as it closes (same
    // timing). It turns around the middle of the glyph's own shape, not of
    // its text box (they differ), so it doesn't wobble.
    TextMetrics {
      id: cogMetrics
      font: cog.font
      text: cog.text
    }
    Text {
      id: cog
      readonly property rect box: cogMetrics.tightBoundingRect
      readonly property real cx: box.x + box.width / 2
      readonly property real cy: baselineOffset + box.y + box.height / 2
      x: Math.round(gear.width / 2 - cx)
      y: Math.round(gear.height / 2 - cy)
      text: gear.text
      color: gear.color
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
      font.bold: true
      renderType: Text.QtRendering   // stays smooth while rotated
      antialiasing: true
      Behavior on color { ColorAnimation { duration: 150 } }
      transform: Rotation {
        origin.x: cog.cx
        origin.y: cog.cy
        angle: hover.hovered ? 60 : 0
        Behavior on angle { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
      }
    }
  }
}
