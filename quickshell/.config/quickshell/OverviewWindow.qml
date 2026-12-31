// OverviewWindow.qml — one window in the overview: its picture, taken by Hyprland, and
// its border. Hyprland takes none of a window that's nowhere on the screen, not even its
// edge (two columns away or more): that one has its icon and its name. The picture is from when the overview
// opened, not live: asking Hyprland for one of a window that has just gone breaks
// quickshell's connection to it, and with it the whole shell. (It also cost 12% of a core.)

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Item {
  id: root

  required property string address
  required property var overview            // OverviewModel
  required property real progress
  required property bool settled        // open, and done coming in: changes glide

  // the last ones stay while it goes
  property var info: null
  property var place: ({ x: 0, y: 0, s: 1, on: false, here: false })
  readonly property var info_: overview.byAddress[address]
  readonly property var place_: overview.places[address]
  onInfo_Changed: if (info_) info = info_
  onPlace_Changed: if (place_) place = place_

  readonly property bool selected: overview.at === address
  readonly property bool ready: shot.hasContent
  readonly property real w: info?.size[0] ?? 100
  readonly property real h: info?.size[1] ?? 100
  // is it on the workspace that's on the screen?
  readonly property bool onScreen: info?.workspace.name === overview.home
  readonly property bool above: overview.rows.findIndex(r => r.name === info?.workspace.name) < overview.rows.findIndex(r => r.name === overview.home)

  signal chosen()
  signal closing()
  signal dropped(real y)

  // ── where ──
  property real gx: place.x
  property real gy: place.y
  property real gs: place.s
  property real seen: place.on ? 1 : 0
  Behavior on gx { enabled: root.settled; Anim { kind: "enter" } }
  Behavior on gy { enabled: root.settled; Anim { kind: "enter" } }
  Behavior on gs { enabled: root.settled; Anim { kind: "enter" } }
  Behavior on seen { enabled: root.settled; Anim {} }

  readonly property real p: progress
  readonly property real s: onScreen ? 1 + (gs - 1) * p : gs
  x: (onScreen ? (info?.at[0] ?? 0) * (1 - p) + gx * p : gx) + drag.dx
  y: (onScreen ? (info?.at[1] ?? 0) * (1 - p) + gy * p : gy + (above ? -1 : 1) * overview.height * 0.35 * (1 - p)) + drag.dy
  width: w * s
  height: h * s
  opacity: seen * (onScreen ? 1 : p)
  visible: opacity > 0
  z: drag.active ? 3 : selected ? 2 : info?.floating ? 1 : 0

  // ── the picture ──
  Rectangle { anchors.fill: parent; color: Theme.bg0 }      // a terminal is see-through
  Item {
    width: root.w
    height: root.h
    scale: root.s
    transformOrigin: Item.TopLeft
    layer.enabled: true
    layer.smooth: true
    layer.mipmap: true
    ScreencopyView {
      id: shot
      anchors.fill: parent
      captureSource: Hyprland.toplevels.values.find(t => "0x" + t.address === root.address)?.wayland ?? null
    }
    // another size (what it was stacked with closed, say): a new picture, once it has drawn itself
    readonly property string size: root.w + "x" + root.h
    onSizeChanged: if (root.settled) resized.restart()
    Timer { id: resized; interval: 200; onTriggered: if (shot.hasContent) shot.captureFrame() }
  }
  // until it's there, or if it can't be
  Column {
    anchors.centerIn: parent
    visible: !shot.hasContent
    spacing: Theme.pad
    readonly property bool roomy: root.width > 400
    Image {
      anchors.horizontalCenter: parent.horizontalCenter
      width: parent.roomy ? 96 : Math.min(48, root.width / 3)
      height: width
      sourceSize: Qt.size(192, 192)
      source: Quickshell.iconPath(Sys.entry(root.info?.class ?? "")?.icon ?? root.info?.class ?? "", "application-x-executable")
      asynchronous: true
    }
    Label {
      readonly property var l: root.overview.label(root.address)
      visible: root.width > 120
      width: Math.min(implicitWidth, root.width * 0.8)
      anchors.horizontalCenter: parent.horizontalCenter
      elide: Text.ElideRight
      color: Theme.fg4
      text: parent.roomy && l.title !== "" ? l.name + ", " + l.title : l.name
    }
  }

  // outside the picture, as Hyprland draws it
  Rectangle {
    anchors.fill: parent
    anchors.margins: -Theme.line
    color: "transparent"
    border.width: Theme.line
    border.color: root.selected ? (root.settled ? Theme.accent : Theme.gray) : mouse.containsMouse && root.settled ? Theme.fg4 : Theme.bg1
    Behavior on border.color { CAnim {} }
  }

  // ── the mouse ──
  QtObject {
    id: drag
    property bool active: false
    property real dx: 0
    property real dy: 0
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.settled
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    property point from
    onPressed: e => { const p = mapToItem(null, e.x, e.y); from = Qt.point(p.x, p.y) }
    onPositionChanged: e => {
      if (!(e.buttons & Qt.LeftButton)) return
      const p = mapToItem(null, e.x, e.y)
      if (!drag.active && Math.hypot(p.x - from.x, p.y - from.y) < 12) return
      drag.active = true
      drag.dx = p.x - from.x
      drag.dy = p.y - from.y
    }
    onReleased: e => {
      if (!drag.active) return
      const y = mapToItem(null, e.x, e.y).y
      back.start()
      root.dropped(y)
    }
    onCanceled: if (drag.active) back.start()
    onClicked: e => {
      if (drag.active) return
      if (e.button === Qt.MiddleButton) root.closing(); else root.chosen()
    }
  }
  ParallelAnimation {
    id: back
    Anim { target: drag; property: "dx"; to: 0; kind: "enter" }
    Anim { target: drag; property: "dy"; to: 0; kind: "enter" }
    onFinished: drag.active = false
  }
}
