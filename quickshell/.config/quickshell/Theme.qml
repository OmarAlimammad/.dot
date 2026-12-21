pragma Singleton
// Theme.qml — gruvbox dark.

import QtQuick
import Quickshell

Singleton {
  // backgrounds
  readonly property color bg0h: "#1d2021"
  readonly property color bg0:  "#282828"
  readonly property color bg1:  "#3c3836"
  readonly property color bg2:  "#504945"
  readonly property color bg3:  "#665c54"
  readonly property color bg4:  "#7c6f64"

  // foregrounds
  readonly property color fg0:  "#fbf1c7"
  readonly property color fg1:  "#ebdbb2"
  readonly property color fg4:  "#a89984"
  readonly property color gray: "#928374"

  // dark / bright
  readonly property color red:     "#cc241d"
  readonly property color redB:    "#fb4934"
  readonly property color green:   "#98971a"
  readonly property color greenB:  "#b8bb26"
  readonly property color yellow:  "#d79921"
  readonly property color yellowB: "#fabd2f"
  readonly property color blue:    "#458588"
  readonly property color blueB:   "#83a598"
  readonly property color purple:  "#b16286"
  readonly property color purpleB: "#d3869b"
  readonly property color aqua:    "#689d6a"
  readonly property color aquaB:   "#8ec07c"
  readonly property color orange:  "#d65d0e"
  readonly property color orangeB: "#fe8019"

  // Cards (OSD, panels, menus, the lock screen): bg0 at 92%, Hyprland blurs
  // what's behind them (layerrules.lua). The bar itself has no background.
  readonly property color barBg: Qt.rgba(40 / 255, 40 / 255, 40 / 255, 0.92)

  readonly property string font: "FiraCode Nerd Font Propo"

  // Type scale: every text size in the shell is one of these.
  readonly property int textXs: 11      // captions, counters, times
  readonly property int textSm: 12      // secondary lines
  readonly property int textMd: 13      // body text in panels and menus
  readonly property int fontSize: 14    // the bar; titles
  readonly property int iconSm: 16      // icons in rows, tiles, sliders, menus
  readonly property int iconLg: 20      // the big icon of a group (play)
  readonly property int display: 28     // empty-state and header icons, emoji

  readonly property int barHeight: 30   // including the 2px bottom border
  readonly property int border: 2
  readonly property int pad: 8          // left / right padding of every module

  // Off toggles in the controls drawer
  readonly property real dim: 0.3
}
