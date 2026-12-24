// TipLayer.qml — the tooltip card under the bar, one per bar. It grows out of
// the module you hover, and glides (and changes size) to the next one.
//
// A window of its own as wide as the bar, so nothing resizes while it moves;
// clicks go through. Its height only grows, when a taller card comes along.

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: win

  required property var bar            // the Bar this belongs to
  screen: bar.screen

  readonly property bool mine: Tips.current !== null && Tips.current.QsWindow.window === bar
  property Item module: null           // what the card shows

  anchors { top: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "quickshell-tip"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region {}
  color: "transparent"
  visible: reveal.alive

  property int tallest: 1
  implicitHeight: tallest
  function fit() { tallest = Math.max(tallest, card.y + card.goalH) }

  Reveal {
    id: reveal
    open: Tips.open && win.mine
    onAliveChanged: {
      // the same card again changes no size: fit the window here as well
      if (alive) { win.fit(); return }
      win.settled = false
      win.tallest = 1
      win.module = null
    }
    onOpenChanged: if (open && !win.settled) settle.restart()
  }
  // Glide only once it's really there: the first size and place come at once.
  property bool settled: false
  Timer { id: settle; interval: 50; onTriggered: win.settled = true }

  property real cx: 0                  // the middle of the module
  function place() { if (module) cx = module.mapToItem(null, module.width / 2, 0).x }
  function follow() {
    if (!mine || module === Tips.current) return
    const swap = module !== null
    module = Tips.current
    place()
    if (swap) freshen.restart()
  }
  onMineChanged: follow()
  Connections { target: Tips; function onCurrentChanged() { win.follow() }
                              function onOpenChanged() { win.follow() } }
  Connections { target: win.module; function onWidthChanged() { win.place() } }

  Card {
    id: card
    readonly property int goalW: body.implicitWidth + 2 * Theme.sp.md
    readonly property int goalH: body.implicitHeight + 2 * Theme.sp.md
    readonly property int goalX: Math.round(Math.max(Theme.gap,
      Math.min(win.width - goalW - Theme.gap, win.cx - goalW / 2)))
    onGoalHChanged: win.fit()

    x: goalX
    y: Theme.barHeight + Theme.gap
    width: goalW
    height: goalH
    clip: true
    Behavior on x { enabled: win.settled; Anim {} }
    Behavior on width { enabled: win.settled; Anim {} }
    Behavior on height { enabled: win.settled; Anim {} }

    // out of the module: from its middle, a little up and a little smaller
    opacity: Math.min(1, reveal.progress * 1.5)
    transform: [
      Scale {
        origin.x: win.cx - card.x
        origin.y: 0
        xScale: Theme.grow + (1 - Theme.grow) * reveal.progress
        yScale: xScale
      },
      Translate { y: -Theme.rise * (1 - reveal.progress) }
    ]
    layer.enabled: reveal.moving        // native text doesn't scale cleanly
    layer.smooth: true

    Loader {
      id: body
      onLoaded: if (win.settled) freshen.restart()
      x: Theme.sp.md
      y: Theme.sp.md
      sourceComponent: win.module ? (win.module.tipComponent ?? plain) : null
      Anim { id: freshen; target: body; property: "opacity"; from: 0; to: 1 }
    }
  }

  Component {
    id: plain
    Tip {
      icon: win.module?.tipIcon ?? ""
      title: win.module?.tipTitle ?? ""
      hue: win.module?.tipHue ?? Theme.textMid
      lines: win.module?.tipLines ?? []
      meter: win.module?.tipMeter ?? -1
      rows: win.module?.tipRows ?? []
    }
  }
}
