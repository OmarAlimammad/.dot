// Indicators.qml — a small coloured glyph for each toggle that is on
// (caffeine, night light, grayscale), sliding in when it turns on and out when
// it turns off, so nothing stays on by accident. Click one to turn it off.
// (Do not disturb shows on the bell.) The rest is in the settings panel.

import QtQuick

Row {
  id: root
  height: Theme.barHeight - Theme.border

  Repeater {
    model: [
      { key: "caffeine", icon: "\u{f0f4}", color: Theme.yellowB, title: "Caffeine",
        tip: "The screen won't dim, lock or sleep", off: () => Toggles.toggleCaffeine() },
      { key: "night", icon: "\u{f0594}", color: Theme.purpleB, title: "Night light",
        tip: "Warm screen, 3500K", off: () => Toggles.toggleNight() },
      { key: "grayscale", icon: "\u{f0301}", color: Theme.fg1, title: "Grayscale",
        tip: "The whole screen in gray", off: () => Toggles.toggleGrayscale() },
    ]

    Item {
      id: slot
      required property var modelData
      readonly property bool on: Toggles[modelData.key] === true

      height: root.height
      width: on ? mod.implicitWidth : 0
      clip: true
      Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

      Module {
        id: mod
        anchors.right: parent.right
        padLeft: 6
        padRight: 6
        text: slot.modelData.icon
        color: slot.modelData.color
        opacity: slot.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        tipIcon: text
        tipAccent: slot.modelData.color
        tipTitle: slot.modelData.title + " · on"
        tip: slot.modelData.tip
        onClicked: slot.modelData.off()
      }
    }
  }
}
