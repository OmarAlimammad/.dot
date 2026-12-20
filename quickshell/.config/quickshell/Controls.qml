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

      Module {
        text: Toggles.dnd ? "\u{f009b}" : "\u{f009a}"
        color: Toggles.dnd ? Theme.orangeB : Theme.bg4
        textOpacity: Toggles.dnd ? 1 : Theme.dim
        tip: "Do not disturb: " + (Toggles.dnd ? "on" : "off")
        onClicked: root.run(root.s + "dnd.sh --toggle")
        onRightClicked: root.run("makoctl restore")
      }

      Module {
        text: "\u{f0f4}"
        color: Toggles.caffeine ? Theme.yellowB : Theme.bg4
        textOpacity: Toggles.caffeine ? 1 : Theme.dim
        tip: Toggles.caffeine ? "Caffeine Active" : "Caffeine Inactive"
        onClicked: root.run(root.s + "caffeine.sh --toggle")
      }

      Module {
        text: "\u{f0594}"
        color: Toggles.night ? Theme.purpleB : Theme.bg4
        textOpacity: Toggles.night ? 1 : Theme.dim
        tip: "Night light: " + (Toggles.night ? "on" : "off")
        onClicked: root.run(root.s + "sunset.sh")
      }

      Module {
        text: "\u{f0301}"
        color: Toggles.grayscale ? Theme.fg1 : Theme.bg4
        textOpacity: Toggles.grayscale ? 1 : Theme.dim
        tip: "Grayscale: " + (Toggles.grayscale ? "on" : "off")
        onClicked: root.run(root.s + "grayscale.sh")
      }

      Module {
        text: Toggles.layout === "scrolling" ? "\u{f056c}" : "\u{f0574}"
        color: Theme.aquaB
        tip: "Layout: " + Toggles.layout
        onClicked: {
          Quickshell.execDetached(["hyprctl", "eval", "toggle_layout()"])
          layoutRefresh.restart()
        }
        Timer { id: layoutRefresh; interval: 150; onTriggered: Toggles.refresh() }
      }
    }
  }

  Module {
    text: "\u{f0493}"
    color: Toggles.on.length > 0 ? Theme.yellowB : Theme.fg4
    tip: Toggles.on.length > 0 ? "On: " + Toggles.on.join(", ") : "Controls"
    onClicked: root.run("pkill -x rofi || " + root.s + "toggles.sh")
  }
}
