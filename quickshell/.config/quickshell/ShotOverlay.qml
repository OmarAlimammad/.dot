// ShotOverlay.qml — the frozen screen you pick a screenshot from (Shot.qml),
// one per monitor:
//
//   drag                  a region (W × H next to the cursor)
//   hold Space + drag     move the region instead of growing it
//   click a window        that window (highlighted under the pointer)
//   click the desktop     the whole monitor
//   Esc / right-click     cancel
//
// A loupe next to the cursor magnifies the pixels under it, 8×, unsmoothed,
// for exact edges. The rest of the screen is dimmed; the pick has a yellow
// border, like the OSD.

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: win

  required property var modelData       // the ShellScreen
  screen: modelData
  readonly property string name: modelData.name

  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "quickshell-shot"     // no_anim (layerrules.lua)
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  color: "black"

  // physical pixels per logical one
  readonly property real ratio: frozen.sourceSize.width > 0 ? frozen.sourceSize.width / width : 1
  readonly property var windows: Shot.windows.filter(w => w.monitor === win.name)

  // pointer and drag state, in logical coordinates
  property bool inside: false
  property real mx: 0
  property real my: 0
  property bool pressed: false
  property bool dragging: false
  property real sx: 0                   // where the drag started
  property real sy: 0
  property bool moving: false           // Space held

  function clampRect(x, y, w, h) {
    const x0 = Math.max(0, Math.min(width, x))
    const y0 = Math.max(0, Math.min(height, y))
    const x1 = Math.max(0, Math.min(width, x + w))
    const y1 = Math.max(0, Math.min(height, y + h))
    return { x: x0, y: y0, w: x1 - x0, h: y1 - y0 }
  }

  // the window under the pointer, topmost first
  readonly property var hovered: {
    if (!inside || dragging) return null
    for (const w of windows)
      if (mx >= w.x && mx < w.x + w.w && my >= w.y && my < w.y + w.h) return w
    return null
  }

  // what a release / click would take right now
  readonly property var pick: {
    if (dragging)
      return clampRect(Math.min(sx, mx), Math.min(sy, my), Math.abs(mx - sx), Math.abs(my - sy))
    if (!inside) return null
    if (hovered) return clampRect(hovered.x, hovered.y, hovered.w, hovered.h)
    return { x: 0, y: 0, w: width, h: height }
  }
  readonly property string what: dragging ? "" : hovered ? hovered.label : inside ? "screen" : ""

  // ── the frozen picture, dimmed outside the pick ────────────────────────────
  Image {
    id: frozen
    anchors.fill: parent
    source: Shot.dir !== "" ? "file://" + Shot.dir + "/" + win.name + ".ppm" : ""
    asynchronous: false                 // there from the first frame: no flash
    smooth: true
  }

  // the dimming: four bands around the pick (or the whole screen)
  readonly property color shade: Qt.rgba(0, 0, 0, 0.45)
  readonly property var hole: pick ?? { x: 0, y: 0, w: 0, h: 0 }
  Rectangle { color: win.shade; x: 0; y: 0; width: win.width; height: win.hole.y }
  Rectangle { color: win.shade; x: 0; y: win.hole.y + win.hole.h; width: win.width; height: win.height - y }
  Rectangle { color: win.shade; x: 0; y: win.hole.y; width: win.hole.x; height: win.hole.h }
  Rectangle { color: win.shade; x: win.hole.x + win.hole.w; y: win.hole.y; width: win.width - x; height: win.hole.h }

  // the pick's border, just outside it (inside it at the screen's edges)
  Rectangle {
    visible: win.pick !== null && win.hole.w > 0 && win.hole.h > 0
    readonly property int b: Theme.border
    x: Math.max(0, win.hole.x - b)
    y: Math.max(0, win.hole.y - b)
    width: Math.min(win.width, win.hole.x + win.hole.w + b) - x
    height: Math.min(win.height, win.hole.y + win.hole.h + b) - y
    color: "transparent"
    border.width: b
    border.color: Theme.yellow
  }

  // ── the mouse and the keys ────────────────────────────────────────────────
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.CrossCursor
    focus: true

    property real lastX: 0
    property real lastY: 0

    onEntered: win.inside = true
    onExited: win.inside = false

    onPositionChanged: e => {
      win.inside = true
      if (win.pressed && win.moving && win.dragging) {
        win.sx += e.x - lastX
        win.sy += e.y - lastY
      }
      win.mx = e.x
      win.my = e.y
      lastX = e.x
      lastY = e.y
      if (win.pressed && !win.dragging
          && Math.abs(e.x - win.sx) + Math.abs(e.y - win.sy) > 4)
        win.dragging = true
    }

    onPressed: e => {
      if (e.button === Qt.RightButton) { Shot.cancel(); return }
      win.pressed = true
      win.sx = e.x
      win.sy = e.y
      lastX = e.x
      lastY = e.y
    }

    onReleased: e => {
      if (e.button !== Qt.LeftButton || !win.pressed) return
      win.mx = e.x
      win.my = e.y
      win.inside = true
      const p = win.pick                // before the reset: a drag's pick needs dragging
      win.pressed = false
      win.dragging = false
      // this window goes away during finish(): nothing after it
      if (!p || p.w < 1 || p.h < 1) Shot.cancel()
      else Shot.finish(win.name, p.x, p.y, p.w, p.h)
    }

    Keys.onPressed: e => {
      if (e.key === Qt.Key_Escape) { Shot.cancel(); e.accepted = true }
      else if (e.key === Qt.Key_Space) { win.moving = true; e.accepted = true }
    }
    Keys.onReleased: e => {
      if (e.key === Qt.Key_Space && !e.isAutoRepeat) { win.moving = false; e.accepted = true }
    }

    Component.onCompleted: forceActiveFocus()
  }

  // ── the loupe, next to the cursor ─────────────────────────────────────────
  Column {
    id: loupe
    visible: win.inside
    spacing: 4

    readonly property int zoom: 8
    readonly property int cells: 15                   // pixels across
    readonly property int size: cells * zoom          // 120
    // down-right of the cursor; flipped near the right / bottom edges
    x: win.mx + 24 + width > win.width ? win.mx - 24 - width : win.mx + 24
    y: win.my + 24 + height > win.height ? win.my - 24 - height : win.my + 24

    Rectangle {
      width: loupe.size + 2 * Theme.border
      height: width
      color: Theme.bg0h
      border.width: Theme.border
      border.color: Theme.bg2

      Item {
        x: Theme.border
        y: Theme.border
        width: loupe.size
        height: loupe.size
        clip: true

        // the same picture, one physical pixel = zoom × zoom, the pixel under
        // the cursor in the middle cell
        Image {
          source: frozen.source
          smooth: false
          mipmap: false
          width: frozen.sourceSize.width * loupe.zoom
          height: frozen.sourceSize.height * loupe.zoom
          readonly property int px: Math.floor(win.mx * win.ratio)
          readonly property int py: Math.floor(win.my * win.ratio)
          x: (Math.floor(loupe.cells / 2) - px) * loupe.zoom
          y: (Math.floor(loupe.cells / 2) - py) * loupe.zoom
        }

        // the pixel under the cursor
        Rectangle {
          x: Math.floor(loupe.cells / 2) * loupe.zoom - 1
          y: x
          width: loupe.zoom + 2
          height: width
          color: "transparent"
          border.width: 1
          border.color: Theme.fg0
        }
      }
    }

    // what you'd take: "firefox  1280 × 720", or the region's size
    Rectangle {
      width: label.implicitWidth + 16
      height: label.implicitHeight + 8
      color: Theme.barBg
      visible: win.pick !== null

      Text {
        id: label
        anchors.centerIn: parent
        text: {
          const p = win.pick
          if (!p) return ""
          const size = Math.round(p.w * win.ratio) + " × " + Math.round(p.h * win.ratio)
          return win.what !== "" ? win.what + "  " + size : size
        }
        textFormat: Text.PlainText
        color: Theme.fg1
        font.family: Theme.font
        font.pixelSize: Theme.textSm
        font.bold: true
        renderType: Text.NativeRendering
      }
    }
  }
}
