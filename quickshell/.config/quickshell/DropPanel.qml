// DropPanel.qml — the window of everything that drops down from the top: the
// settings, the notification history, the calendar, the system. The card slides in from
// above the screen, behind the bar (the bar is on the overlay layer, this on
// the top one), and back up again; `reveal` drives it, so it turns around
// from wherever it is.
//
// The window reaches the top of the screen and keeps one size, the tallest
// the card can get: only the card moves and changes inside it. Clicks around
// the card go through; a click elsewhere or Esc asks to close (`dismissed`).
// The thin gaps to the bar and to the screen's edge belong to the panel: a
// pointer that overshoots the card must not focus or click the window behind.
// The rest of the screen's left and right edges: EdgeGuard.qml.
//
// Over a fullscreen window (no bar then) it takes the overlay layer, or the
// window would hide it, and goes up to the top, as when the bar is hidden.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  required property Reveal reveal
  property string name: "panel"          // the layer's namespace: quickshell-<name>
  property bool centered: false          // under the clock, else in the right corner
  property bool left: false              // … or the left one
  property bool exclusive: false         // takes the keyboard outright (the share picker)
  property int cardWidth: 400
  property real cardHeight: 0
  property real maxHeight: room
  property bool animateHeight: false     // the card's height glides (the contents don't animate their own)
  property alias card: card
  default property alias content: inside.data

  signal dismissed()

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]

  readonly property bool fullscreen: Fullscreen.on(screen?.name ?? "")
  readonly property int top_: (Toggles.bar && !fullscreen ? Theme.barHeight : 0) + Theme.gap
  readonly property int room: (screen?.height ?? 1080) - Theme.barHeight - 2 * Theme.gap

  anchors { top: true; right: !centered && !left; left: left }
  readonly property int edge: centered ? 0 : Theme.gap      // between the card and the screen's edge
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: fullscreen ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.namespace: "quickshell-" + name
  WlrLayershell.keyboardFocus: !reveal.open ? WlrKeyboardFocus.None
    : exclusive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

  // A panel opened from the search has the keyboard at once, but when the menu's
  // window goes, a moment later, Hyprland gives it to the window behind. While
  // that can happen, a panel that loses it takes it back (a new grab does it).
  property bool arriving: true
  Timer { interval: 1000; running: win.reveal.open; onTriggered: win.arriving = false }
  property bool regrab: false
  Timer { interval: 15; running: win.regrab; onTriggered: win.regrab = false }
  Item {
    readonly property bool typing: Window.active
    onTypingChanged: if (!typing && win.arriving && win.reveal.open) win.regrab = true
  }

  implicitWidth: cardWidth + edge      // (or its widest)
  implicitHeight: Theme.barHeight + Theme.gap + Math.min(maxHeight, room)
  color: "transparent"
  // on its way out it's only a picture
  mask: reveal.open ? onCard : nothing
  Region { id: nothing }
  Region { id: onCard; item: hold }

  HyprlandFocusGrab {
    active: win.reveal.open && !win.regrab
    windows: [win]
    onCleared: if (win.reveal.open) win.dismissed()
  }

  // 0 … 1 for section i of n: each starts a little after the one before
  function part(i, n) {
    const from = Theme.stagger * i / Math.max(1, n)
    return Math.max(0, Math.min(1, (reveal.progress - from) / (1 - from)))
  }

  // the card and the gaps around it
  MouseArea {
    id: hold
    x: win.left ? 0 : card.x
    y: Math.min(card.y, win.top_ - Theme.gap)
    width: card.width + win.edge
    height: Math.max(0, card.y + card.height - y)
    acceptedButtons: Qt.AllButtons
    onWheel: w => w.accepted = true
  }

  // With no background the bar doesn't hide the card on its way: cut it off
  // at the bar's lower edge instead.
  Item {
    id: below
    readonly property int cut: Theme.barSolid ? 0 : win.top_ - Theme.gap
    y: cut
    width: win.width
    height: win.height - cut
    clip: cut > 0

    Item {
      y: -below.cut
      width: win.width
      height: win.height

      Card {
        id: card
        x: Math.round((win.width - win.edge - width) / 2) + (win.left ? win.edge : 0)
        width: win.cardWidth
        height: Math.min(win.cardHeight, win.room)
        y: Math.round(win.top_ - (win.top_ + height) * (1 - win.reveal.progress))
        clip: true
        Behavior on height { enabled: win.animateHeight && win.reveal.progress === 1; Anim {} }
        Behavior on width { enabled: win.reveal.progress === 1; Anim {} }

        Item { id: inside; anchors.fill: parent }
      }
    }
  }

  FirstFrame { reveal: win.reveal }
}
