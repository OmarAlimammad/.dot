pragma Singleton
// Theme.qml — every colour, size and motion value the shell uses. Nothing
// else hardcodes one: change it here and it changes everywhere.
//
//   palette    gruvbox dark, untouched
//   roles      what a colour is for: surfaces (depth = stepping up through
//              the bg shades), text (hierarchy = fg0 → fg1 → fg4 → gray),
//              the accent (aqua: active, focused, selected) and meaning
//              (yellow warning, red critical, green success)
//   hues       each feature's own colour (clock purple, volume yellow …):
//              the colourful part, used for that feature's text and icons,
//              never for chrome
//   space      one spacing scale; radius (square: 0) and sizes
//   motion     durations and curves; `motion` scales them all (0 = off)
//
// Reduced motion: `qs ipc call motion toggle` (kept in theme.json, across
// restarts). It sets every duration to 0.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: theme

  // ── palette ───────────────────────────────────────────────────────────────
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
  readonly property color fg2:  "#d5c4a1"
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

  // "on": the feature's hue over the surface, stronger under the mouse
  function onFill(c, hovered, pressed) { return alpha(c, pressed ? 0.42 : hovered ? 0.32 : 0.22) }

  // a palette colour at some opacity (the only way off the palette)
  function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

  // the bright twin of a dark accent (hover, "on"); anything else as is
  function bright(c) {
    const pairs = [[red, redB], [green, greenB], [yellow, yellowB], [blue, blueB],
                   [purple, purpleB], [aqua, aquaB], [orange, orangeB], [fg4, fg1], [gray, fg4]]
    for (const p of pairs) if (Qt.colorEqual(c, p[0])) return p[1]
    return c
  }

  // ── roles: surfaces, deepest first ────────────────────────────────────────
  // Every floating card (panels, menus, tooltips, OSD, notifications) is the
  // same glass: bg0 at 92%, Hyprland blurs what's behind (layerrules.lua).
  // Its edge is a quiet 2px bg1, like an unfocused window's, or a card over a
  // dark window would have no outline. What sits on a card steps up one shade
  // per level, without borders.
  readonly property color bar: bg0                    // solid, or not drawn at all (barSolid, below)
  readonly property color card: alpha(bg0, 0.92)
  readonly property color cardEdge: bg1
  readonly property color well: alpha(bg0h, 0.7)     // sunk into a card (unfolded lists)
  readonly property color control: bg1                // a button, tile or field at rest
  readonly property color controlHover: bg2
  readonly property color controlPressed: bg3
  readonly property color raised: bg2                 // the same on a control-coloured surface
  readonly property color raisedHover: bg3
  readonly property color raisedPressed: bg4
  readonly property color track: bg2                  // slider and meter tracks

  // ── roles: text ───────────────────────────────────────────────────────────
  readonly property color textHi: fg0                 // titles, the selected row
  readonly property color textBody: fg1               // body
  readonly property color textMid: fg4                // secondary values, icons at rest
  readonly property color textLow: gray               // labels, captions, timestamps
  readonly property color textOff: bg4                // disabled, placeholders

  // ── roles: accent and meaning ─────────────────────────────────────────────
  readonly property color accent: aquaB               // active, focused, selected
  readonly property color accentDim: aqua             // the same, quieter (lines, fills)
  readonly property color warn: yellowB
  readonly property color crit: redB
  readonly property color ok: greenB

  // ── hues: each feature's own colour ───────────────────────────────────────
  readonly property QtObject hue: QtObject {
    readonly property color clock: theme.purple
    readonly property color timer: theme.orange
    readonly property color stopwatch: theme.blue
    readonly property color contest: theme.yellow
    readonly property color columns: theme.fg0
    readonly property color volume: theme.yellow
    readonly property color mic: theme.aqua
    readonly property color battery: theme.green
    readonly property color brightness: theme.orange
    readonly property color wifi: theme.green
    readonly property color bluetooth: theme.blue
    readonly property color media: theme.orange
    readonly property color dnd: theme.orange
    readonly property color caffeine: theme.yellow
    readonly property color night: theme.purple
    readonly property color grayscale: theme.fg4
    readonly property color layout: theme.aqua
    readonly property color power: theme.red
    readonly property color notifs: theme.aqua
    readonly property color record: theme.red
    readonly property color saver: theme.green
    readonly property color balanced: theme.blue
    readonly property color performance: theme.orange
    readonly property color cpu: theme.blue
    readonly property color memory: theme.purple
    readonly property color temperature: theme.orange
    readonly property color disk: theme.green
    // what the search finds, by kind (their bright twins: Menus.hue)
    readonly property color apps: theme.aqua
    readonly property color clipboard: theme.yellow
    readonly property color templates: theme.purple
    readonly property color emoji: theme.orange
    readonly property color keybinds: theme.blue
    readonly property color files: theme.green
    readonly property color windows: theme.aqua
    readonly property color insert: theme.orange
    readonly property color capture: theme.red
    readonly property color toggle: theme.purple
    readonly property color mode: theme.green
    readonly property color panels: theme.blue
  }

  // ── type ──────────────────────────────────────────────────────────────────
  // FiraCode: every digit is the same width, so numbers never jitter.
  readonly property string font: "FiraCode Nerd Font Propo"
  readonly property int textXs: 11      // captions, counters, times, key chips
  readonly property int textSm: 12      // secondary lines
  readonly property int textMd: 13      // body text in panels and menus
  readonly property int fontSize: 14    // the bar; titles
  readonly property int textLg: 16      // a panel's big number (battery %), a menu's search
  readonly property int iconSm: 16      // icons in rows, tiles, sliders, menus
  readonly property int iconLg: 20      // the big icon of a group (play)
  readonly property int display: 28     // empty-state and header icons, emoji

  // ── space ─────────────────────────────────────────────────────────────────
  readonly property QtObject sp: QtObject {
    readonly property int xxs: 2
    readonly property int xs: 4
    readonly property int sm: 8
    readonly property int md: 12
    readonly property int lg: 16
    readonly property int xl: 24
  }

  // Square, like the windows (rounding 0). Kept as tokens so corners stay
  // concentric if this ever changes: an inner corner is the outer one minus
  // the inset between them.
  readonly property int radius: 0
  readonly property int radiusSm: 0
  function inner(outer, inset) { return Math.max(0, outer - inset) }

  // control heights
  readonly property QtObject ctl: QtObject {
    readonly property int sm: 24        // chips, small header buttons
    readonly property int md: 32        // buttons, list rows, sliders
    readonly property int lg: 40        // menu rows
  }

  readonly property int notifWidth: 360 // a notification card
  readonly property int stripe: 3       // the urgency edge of a notification
  readonly property int line: 2         // focus rings, underlines, meters
  readonly property int barHeight: 30   // the bar's window (content is 28)
  readonly property int barContent: barHeight - line
  readonly property int pad: sp.sm      // left / right padding of every bar module
  readonly property int gap: sp.xs      // between floating cards and the bar / screen edges

  readonly property real disabled: 0.4  // opacity of anything that can't be used right now

  // ── motion ────────────────────────────────────────────────────────────────
  // Enter decelerates, exit accelerates and is shorter. Small things (the
  // workspace underline, a dot popping in) may overshoot a little; panels
  // never do. Hyprland's own curves match (animations.lua).
  readonly property real motion: persist.reduceMotion ? 0 : 1

  readonly property QtObject dur: QtObject {
    readonly property int hover: Math.round(120 * theme.motion)   // hover, press
    readonly property int state: Math.round(180 * theme.motion)   // a small state change
    readonly property int enter: Math.round(240 * theme.motion)   // a popup or panel coming in
    readonly property int exit: Math.round(160 * theme.motion)    // … and going
    readonly property int panel: Math.round(280 * theme.motion)   // a panel dropping in (a longer way)
    readonly property int panelExit: Math.round(180 * theme.motion)
    readonly property int list: Math.round(220 * theme.motion)    // list add / remove / move
    readonly property int slow: Math.round(420 * theme.motion)    // the lock screen
    readonly property int breath: 700                             // half a breath of an alarm (critical battery)
  }

  readonly property QtObject ease: QtObject {
    readonly property var standard: [0.2, 0, 0, 1, 1, 1]        // state changes
    readonly property var decel: [0.2, 0.8, 0.2, 1, 1, 1]       // enter
    readonly property var accel: [0.3, 0, 0.8, 0.15, 1, 1]      // exit (Hyprland's "accel")
    readonly property var pop: [0.3, 1.4, 0.5, 1, 1, 1]         // a slight overshoot, small things only
    readonly property var trail: [0.3, 0.45, 0.2, 1, 1, 1]       // slow to leave: the back edge of what stretches
  }

  // Sections of a panel follow it in one after another; the last one starts
  // when the panel is this far along (about 60 ms).
  readonly property real stagger: 0.55

  // How far a popup travels and how much it grows while it comes in
  readonly property int rise: 8
  readonly property int tipDelay: 350   // hovering this long shows a tooltip
  readonly property real grow: 0.96

  function toggleMotion() { persist.reduceMotion = !persist.reduceMotion }
  function setReduceMotion(on) { persist.reduceMotion = on }
  readonly property bool reduceMotion: persist.reduceMotion

  // the bar's background: solid, or none (the menu's "Bar background")
  readonly property bool barSolid: persist.barSolid
  function toggleBarSolid() { persist.barSolid = !persist.barSolid }

  FileView {
    path: Quickshell.statePath("theme.json")
    blockLoading: true
    onAdapterUpdated: writeAdapter()
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
    JsonAdapter {
      id: persist
      property bool reduceMotion: false
      property bool barSolid: true
    }
  }
}
