// TimerRing.qml — the window of "time's up" (RingCard.qml), under the bar's
// clock, over everything, fullscreen too. It never takes the keyboard;
// Its Stop, "timer" in the menu, or a right-click on the clock stops the ringing. Locked: the lock screen shows the card.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: win

  required property Reveal reveal

  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
          ?? Quickshell.screens[0]
  anchors.top: true
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "quickshell-ring"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  margins.top: (Toggles.bar && !Fullscreen.on(screen?.name ?? "") ? Theme.barHeight : 0) + Theme.gap
  implicitWidth: card.implicitWidth
  implicitHeight: card.implicitHeight
  color: "transparent"
  mask: reveal.open ? null : nothing
  Region { id: nothing }

  FirstFrame { reveal: win.reveal }

  RingCard {
    id: card
    width: implicitWidth
    height: implicitHeight
    y: Math.round(-Theme.rise * (1 - win.reveal.progress))
    opacity: Math.min(1, win.reveal.progress * 1.5)
  }
}
