// ShotOverlay.qml — the frozen screen you pick a screenshot from (Shot.qml),
// one per monitor:
//
//   drag                  a region (W × H next to the cursor)
//   hold Space + drag     move the region instead of growing it
//   click a window        that window (highlighted under the pointer)
//   click the desktop     the whole monitor
//   Esc / right-click     cancel
//
// It also picks what to record (Record.qml): the border is red then, and a card
// at the bottom has the sound (S) and the microphone (M). And the part of the
// screen to share (Share.qml): Esc goes back to that picker.
//
// A loupe next to the cursor magnifies the pixels under it, 8×, unsmoothed,
// for exact edges. The rest of the screen is dimmed; the pick has an aqua
// border, which glides from window to window (a region follows the mouse).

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
  readonly property color shade: Theme.alpha(Theme.bg0h, 0.55)
  readonly property var goal: pick ?? { x: 0, y: 0, w: width, h: height }
  // Only what you see glides; a click takes `pick` itself.
  QtObject {
    id: hole
    property real x: win.goal.x
    property real y: win.goal.y
    property real r: win.goal.x + win.goal.w        // right and bottom edge
    property real b: win.goal.y + win.goal.h
    Behavior on x { enabled: !win.dragging; Anim {} }
    Behavior on y { enabled: !win.dragging; Anim {} }
    Behavior on r { enabled: !win.dragging; Anim {} }
    Behavior on b { enabled: !win.dragging; Anim {} }
  }
  Rectangle { color: win.shade; x: 0; y: 0; width: win.width; height: hole.y }
  Rectangle { color: win.shade; x: 0; y: hole.b; width: win.width; height: win.height - y }
  Rectangle { color: win.shade; x: 0; y: hole.y; width: hole.x; height: hole.b - hole.y }
  Rectangle { color: win.shade; x: hole.r; y: hole.y; width: win.width - x; height: hole.b - hole.y }

  // the pick's border, just outside it (inside it at the screen's edges)
  Rectangle {
    visible: win.pick !== null && hole.r > hole.x && hole.b > hole.y
    readonly property int edge: Theme.line
    x: Math.max(0, hole.x - edge)
    y: Math.max(0, hole.y - edge)
    width: Math.min(win.width, hole.r + edge) - x
    height: Math.min(win.height, hole.b + edge) - y
    color: "transparent"
    border.width: edge
    border.color: Shot.toRecord ? Theme.bright(Theme.hue.record) : Theme.accent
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
      else if (Shot.toRecord && e.key === Qt.Key_S) { Record.toggleSound(); e.accepted = true }
      else if (Shot.toRecord && e.key === Qt.Key_M) { Record.toggleMic(); e.accepted = true }
    }
    Keys.onReleased: e => {
      if (e.key === Qt.Key_Space && !e.isAutoRepeat) { win.moving = false; e.accepted = true }
    }

    Component.onCompleted: forceActiveFocus()
  }

  // ── recording: with which sound ───────────────────────────────────────────
  Card {
    visible: (Shot.toRecord || Shot.toShare) && !win.dragging
    anchors.horizontalCenter: parent.horizontalCenter
    y: win.height - height - 48
    width: sounds.implicitWidth + 2 * Theme.sp.md
    height: Theme.ctl.md + 2 * Theme.sp.sm
    // the gaps between the buttons aren't a pick
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons }

    Row {
      id: sounds
      anchors.centerIn: parent
      spacing: Theme.sp.sm
      Icon {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Shot.toShare ? "\u{f1483}" : "\u{f044a}"
        color: Shot.toShare ? Theme.accent : Theme.bright(Theme.hue.record)
      }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: Shot.toShare ? "Pick the part to share" : "Pick what to record"
        color: Theme.textHi
        font.bold: true
        rightPadding: Theme.sp.sm
      }
      Button {
        visible: Shot.toRecord
        icon: Record.sound ? "\u{f057e}" : "\u{f0581}"
        text: "Sound  S"
        on: Record.sound
        hue: Theme.hue.volume
        onClicked: Record.toggleSound()
      }
      Button {
        visible: Shot.toRecord
        icon: Record.mic ? "\u{f036c}" : "\u{f036d}"
        text: "Mic  M"
        on: Record.mic
        hue: Theme.hue.mic
        onClicked: Record.toggleMic()
      }
    }
  }

  // ── the loupe, next to the cursor ─────────────────────────────────────────
  Column {
    id: loupe
    visible: win.inside
    spacing: Theme.sp.xs

    readonly property int zoom: 8
    readonly property int cells: 15                   // pixels across
    readonly property int size: cells * zoom          // 120
    // down-right of the cursor; flipped near the right / bottom edges
    x: win.mx + 24 + width > win.width ? win.mx - 24 - width : win.mx + 24
    y: win.my + 24 + height > win.height ? win.my - 24 - height : win.my + 24

    Rectangle {
      width: loupe.size + 2 * Theme.line
      height: width
      color: Theme.bg0h
      border.width: Theme.line
      border.color: Theme.controlHover

      Item {
        x: Theme.line
        y: Theme.line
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
          border.color: Theme.textHi
        }
      }
    }

    // what you'd take: "firefox  1280 × 720", or the region's size
    Card {
      width: label.implicitWidth + 2 * Theme.sp.md
      height: Theme.ctl.sm + Theme.sp.xs
      visible: win.pick !== null

      Label {
        id: label
        anchors.centerIn: parent
        text: {
          const p = win.pick
          if (!p) return ""
          const size = Math.round(p.w * win.ratio) + " × " + Math.round(p.h * win.ratio)
          return win.what !== "" ? win.what + "  " + size : size
        }
        color: Theme.textHi
        font.pixelSize: Theme.textSm
        font.bold: true
      }
    }
  }
}
