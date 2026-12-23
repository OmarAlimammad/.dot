// ShotEditor.qml — draw on a screenshot (Shot.qml): the pencil on the preview
// card opens it.
//
//   A arrow   R box   P pen   H marker   T text   B blur   N numbers   V move
//   1-9 colour        [ ] or the wheel: size        Shift: straight / square
//   Ctrl+Z undo       Ctrl+Shift+Z / Ctrl+Y redo    Del: the mark picked with V
//   Enter / Ctrl+C / Ctrl+S  copy & save            Esc  leave (twice, if you drew)
//   right-click       undo the mark under the pointer
//
// `canvas` is as big as the picture, in its pixels; on the screen it's scaled
// down to fit. Saving grabs `canvas` at that full size, so what comes out is
// exactly what you see, and what you didn't draw on stays untouched.
// The marks are plain objects (ShotMark.qml) in an array that is replaced,
// never changed: undo is going back to an older array.

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: win

  required property Reveal reveal

  screen: Quickshell.screens.find(s => s.name === Shot.shotMonitor) ?? Quickshell.screens[0]
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "quickshell-shot-edit"
  WlrLayershell.keyboardFocus: reveal.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"
  mask: reveal.open ? everything : nothing
  Region { id: nothing }
  Region { id: everything; item: backdrop }

  FirstFrame { reveal: win.reveal }

  readonly property var tools: [
    { id: "arrow",  key: "A", icon: "\u{f005c}", name: "Arrow" },
    { id: "box",    key: "R", icon: "\u{f0e5f}", name: "Box" },
    { id: "pen",    key: "P", icon: "\u{f03eb}", name: "Pen" },
    { id: "marker", key: "H", icon: "\u{f0e31}", name: "Marker" },
    { id: "text",   key: "T", icon: "\u{f0284}", name: "Text" },
    { id: "blur",   key: "B", icon: "\u{f00b5}", name: "Blur" },
    { id: "step",   key: "N", icon: "\u{f0ca0}", name: "Numbers" },
    { id: "move",   key: "V", icon: "\u{f01be}", name: "Move" },
  ]
  readonly property var inks: [
    { name: "Red", color: Theme.redB }, { name: "Orange", color: Theme.orangeB },
    { name: "Yellow", color: Theme.yellowB }, { name: "Green", color: Theme.greenB },
    { name: "Aqua", color: Theme.aquaB }, { name: "Blue", color: Theme.blueB },
    { name: "Purple", color: Theme.purpleB }, { name: "White", color: Theme.fg0 },
    { name: "Black", color: Theme.bg0h },
  ]
  readonly property string source: Shot.editFile !== "" ? "file://" + Shot.editFile : ""

  // ── the marks ─────────────────────────────────────────────────────────────
  property var marks: []
  property var past: []
  property var future: []
  property var draft: null              // being drawn right now
  property int picked: -1               // the move tool's
  property point nudge: Qt.point(0, 0)  // how far it's been dragged, until the release
  property bool saving: false
  property string hint: ""              // the button under the pointer
  property bool sure: false             // Esc was pressed once with marks drawn

  function commit(next) {
    past = past.concat([marks])
    future = []
    marks = next
    sure = false
  }
  function undo() {
    if (draft) { draft = null; return }
    if (past.length === 0) return
    picked = -1
    future = future.concat([marks])
    marks = past[past.length - 1]
    past = past.slice(0, -1)
  }
  function redo() {
    if (draft || future.length === 0) return
    picked = -1
    past = past.concat([marks])
    marks = future[future.length - 1]
    future = future.slice(0, -1)
  }
  function drop(i) {
    if (i < 0) return
    picked = -1
    commit(marks.filter((m, k) => k !== i))
  }
  function shifted(m, dx, dy) {
    const out = Object.assign({}, m)
    if (m.points) out.points = m.points.map(p => ({ x: p.x + dx, y: p.y + dy }))
    if (m.x0 !== undefined) { out.x0 += dx; out.y0 += dy }
    if (m.x1 !== undefined) { out.x1 += dx; out.y1 += dy }
    return out
  }
  // the topmost mark at a point of the picture, or -1
  function markAt(x, y) {
    const slack = 6 / fit
    for (let i = marks.length - 1; i >= 0; i--) {
      const b = drawn.itemAt(i)?.box
      if (b && x >= b.x - slack && x <= b.x + b.width + slack
          && y >= b.y - slack && y <= b.y + b.height + slack) return i
    }
    return -1
  }

  function setTool(id) {
    writer.finish()
    picked = -1
    Shot.tool = id
  }
  function setSize(n) { Shot.inkSize = Math.max(0, Math.min(2, n)) }

  function done() {
    if (saving) return
    writer.finish()
    draft = null
    picked = -1
    saving = true
    const ok = canvas.grabToImage(shot => {
      if (shot.saveToFile(Shot.drawnFile)) { Shot.keep(); return }
      console.warn("shot: could not write", Shot.drawnFile)
      win.saving = false
    }, Qt.size(Shot.shotW, Shot.shotH))
    if (!ok) { console.warn("shot: could not grab the picture"); saving = false }
  }
  Connections {
    target: Shot
    function onKeepFailed() { win.saving = false }
  }
  function leave() {
    if (saving) return
    if (marks.length > 0 && !sure) { sure = true; forget.restart(); return }
    Shot.closeEditor()
  }
  Timer { id: forget; interval: 2500; onTriggered: win.sure = false }

  // ── layout ────────────────────────────────────────────────────────────────
  readonly property real unit: Shot.shotScale
  readonly property int top: Theme.sp.lg + bar.height + Theme.sp.lg
  readonly property int bottom: Theme.sp.lg + tips.height + Theme.sp.lg
  // screen size of one pixel of the picture: true size, or smaller to fit
  readonly property real fit: Math.min(1 / unit,
    (width - 2 * Theme.sp.xl) / Math.max(1, Shot.shotW),
    (height - top - bottom) / Math.max(1, Shot.shotH))

  Rectangle {
    id: backdrop
    anchors.fill: parent
    color: Theme.alpha(Theme.bg0h, 0.94)
    opacity: win.reveal.progress
    // clicks beside the picture do nothing; the wheel works everywhere
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: writer.finish()
      onWheel: e => wheel.turn(e.angleDelta.y)
    }
  }

  // one step per notch, also from a touchpad's many small ones
  QtObject {
    id: wheel
    property real sum: 0
    function turn(delta) {
      sum += delta
      if (Math.abs(sum) < 120) return
      win.setSize(Shot.inkSize + (sum > 0 ? 1 : -1))
      sum = 0
    }
  }

  Item {
    id: keys
    focus: true
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: e => {
      const ctrl = e.modifiers & Qt.ControlModifier
      const shift = e.modifiers & Qt.ShiftModifier
      e.accepted = true
      if (e.key === Qt.Key_Escape) win.leave()
      else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.done()
      else if (ctrl) {
        if (e.key === Qt.Key_Z) shift ? win.redo() : win.undo()
        else if (e.key === Qt.Key_Y) win.redo()
        else if (e.key === Qt.Key_C || e.key === Qt.Key_S) win.done()
      }
      else if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) win.drop(win.picked)
      else if (e.key === Qt.Key_BracketLeft) win.setSize(Shot.inkSize - 1)
      else if (e.key === Qt.Key_BracketRight) win.setSize(Shot.inkSize + 1)
      else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) Shot.ink = e.key - Qt.Key_1
      else {
        const t = win.tools.find(t => t.key.charCodeAt(0) === e.key)
        if (t) win.setTool(t.id)
      }
    }
  }

  // ── the picture ───────────────────────────────────────────────────────────
  Item {
    id: stage
    width: Shot.shotW * win.fit
    height: Shot.shotH * win.fit
    x: Math.round((win.width - width) / 2)
    y: Math.round(win.top + (win.height - win.top - win.bottom - height) / 2)
    opacity: win.reveal.progress

    Rectangle {
      anchors.fill: parent
      anchors.margins: -Theme.line
      color: "transparent"
      border.width: Theme.line
      border.color: Theme.cardEdge
    }

    // everything in here is measured in the picture's pixels
    Item {
      id: paper
      width: Shot.shotW
      height: Shot.shotH
      scale: win.fit
      transformOrigin: Item.TopLeft

      // what gets saved
      Item {
        id: canvas
        anchors.fill: parent
        clip: true

        Image {
          anchors.fill: parent
          source: win.source
          asynchronous: false
          smooth: true
          mipmap: win.fit < 0.5
        }

        Repeater {
          id: drawn
          model: win.marks
          ShotMark {
            required property var modelData
            required property int index
            mark: modelData
            source: win.source
            fullW: Shot.shotW
            fullH: Shot.shotH
            unit: win.unit
            x: index === win.picked ? win.nudge.x : 0
            y: index === win.picked ? win.nudge.y : 0
          }
        }
        ShotMark {
          mark: win.draft
          source: win.source
          fullW: Shot.shotW
          fullH: Shot.shotH
          unit: win.unit
        }
      }

      // around the mark the move tool has
      Rectangle {
        readonly property var target: win.picked >= 0 ? drawn.itemAt(win.picked) : null
        readonly property rect box: target ? target.box : Qt.rect(0, 0, 0, 0)
        readonly property real edge: Theme.line / win.fit
        visible: target !== null
        x: box.x - 2 * edge
        y: box.y - 2 * edge
        width: box.width + 4 * edge
        height: box.height + 4 * edge
        color: "transparent"
        border.width: edge
        border.color: Theme.accent
      }

      MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: !win.saving
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Shot.tool === "text" ? Qt.IBeamCursor
                   : Shot.tool === "move" ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
                   : Qt.CrossCursor

        property real fromX: 0
        property real fromY: 0
        function inX(v) { return Math.max(0, Math.min(Shot.shotW, v)) }
        function inY(v) { return Math.max(0, Math.min(Shot.shotH, v)) }

        // the corner being dragged; Shift: a square box, an arrow in 45° steps
        function corner(e) {
          const x = inX(e.x), y = inY(e.y)
          if (!(e.modifiers & Qt.ShiftModifier)) return { x: x, y: y }
          const dx = x - fromX, dy = y - fromY
          if (Shot.tool === "arrow") {
            const a = Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) * Math.PI / 4
            const l = dx * Math.cos(a) + dy * Math.sin(a)
            return { x: fromX + l * Math.cos(a), y: fromY + l * Math.sin(a) }
          }
          const side = Math.min(Math.abs(dx), Math.abs(dy))
          return { x: fromX + Math.sign(dx) * side, y: fromY + Math.sign(dy) * side }
        }

        onPressed: e => {
          win.sure = false
          if (writer.active) { writer.finish(); if (Shot.tool === "text") return }
          if (e.button === Qt.RightButton) { win.draft = null; win.drop(win.markAt(e.x, e.y)); return }
          fromX = inX(e.x)
          fromY = inY(e.y)
          const base = { type: Shot.tool, color: win.inks[Shot.ink].color, size: Shot.inkSize }
          switch (Shot.tool) {
          case "move":
            win.nudge = Qt.point(0, 0)
            win.picked = win.markAt(e.x, e.y)
            break
          case "text":
            writer.start(fromX, fromY)
            break
          case "step":
            win.commit(win.marks.concat([Object.assign(base, {
              x0: fromX, y0: fromY,
              n: 1 + win.marks.reduce((n, m) => m.type === "step" ? Math.max(n, m.n) : n, 0) })]))
            break
          case "pen":
          case "marker":
            win.draft = Object.assign(base, { points: [{ x: fromX, y: fromY }] })
            break
          default:
            win.draft = Object.assign(base, { x0: fromX, y0: fromY, x1: fromX, y1: fromY })
          }
        }

        onPositionChanged: e => {
          if (!pressed) return
          if (Shot.tool === "move" && win.picked >= 0) {
            win.nudge = Qt.point(e.x - fromX, e.y - fromY)
          } else if (win.draft?.points) {
            const pts = win.draft.points
            const p = { x: inX(e.x), y: inY(e.y) }
            let next
            if (e.modifiers & Qt.ShiftModifier) {       // one straight line, level or upright
              if (Math.abs(p.x - fromX) >= Math.abs(p.y - fromY)) p.y = fromY
              else p.x = fromX
              next = [pts[0], p]
            } else {
              const last = pts[pts.length - 1]
              if (Math.hypot(p.x - last.x, p.y - last.y) < 3 / win.fit) return
              next = pts.concat([p])
            }
            win.draft = Object.assign({}, win.draft, { points: next })
          } else if (win.draft) {
            const c = corner(e)
            win.draft = Object.assign({}, win.draft, { x1: c.x, y1: c.y })
          }
        }

        onReleased: e => {
          if (e.button !== Qt.LeftButton) return
          if (Shot.tool === "move") {
            const dx = win.nudge.x, dy = win.nudge.y    // (a point would follow the reset)
            win.nudge = Qt.point(0, 0)
            if (win.picked < 0 || (dx === 0 && dy === 0)) return
            const i = win.picked
            win.commit(win.marks.map((m, k) => k === i ? win.shifted(m, dx, dy) : m))
            win.picked = -1
            win.picked = i                // the marks were made again: find it again
            return
          }
          const d = win.draft
          win.draft = null
          if (!d) return
          // a click without a drag draws nothing (but the pen makes a dot)
          if (d.points ? d.type === "marker" && d.points.length < 2
                       : Math.hypot(d.x1 - d.x0, d.y1 - d.y0) < 4 / win.fit) return
          win.commit(win.marks.concat([d]))
        }
        onCanceled: { win.draft = null; win.nudge = Qt.point(0, 0) }
        onWheel: e => wheel.turn(e.angleDelta.y)
      }

      // text being typed; it becomes a mark on Enter or a click elsewhere
      Rectangle {
        id: writer
        property bool active: false
        visible: active
        width: Math.max(input.implicitWidth, input.font.pixelSize * 0.6) + 2 * input.x
        height: input.implicitHeight + 2 * input.y
        readonly property bool dark: Qt.colorEqual(win.inks[Shot.ink].color, Theme.bg0h)
        color: Theme.alpha(dark ? Theme.fg0 : Theme.bg0h, 0.9)      // as ShotMark's

        function start(px, py) {
          x = px
          y = Math.max(0, py - height / 2)
          active = true
          input.forceActiveFocus()
        }
        function finish() {
          if (!active) return
          const text = input.text
          stop()
          if (text.trim() !== "")
            win.commit(win.marks.concat([{ type: "text", color: win.inks[Shot.ink].color,
                                           size: Shot.inkSize, x0: x, y0: y, text: text }]))
        }
        function stop() {
          active = false
          input.clear()
          keys.forceActiveFocus()
        }

        Rectangle {
          anchors.fill: parent
          anchors.margins: -border.width
          color: "transparent"
          border.width: Theme.line / win.fit
          border.color: Theme.accent
        }

        // the same font and margins as ShotMark's text: it doesn't jump
        TextEdit {
          id: input
          x: Math.round(8 * win.unit)
          y: Math.round(4 * win.unit)
          color: win.inks[Shot.ink].color
          selectionColor: Theme.accentDim
          selectedTextColor: Theme.bg0h
          textFormat: TextEdit.PlainText
          font.family: Theme.font
          font.bold: true
          font.pixelSize: Math.round([18, 26, 40][Shot.inkSize] * win.unit)
          renderType: TextEdit.CurveRendering
          Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) { writer.stop(); e.accepted = true }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
              if (e.modifiers & Qt.ShiftModifier) insert(cursorPosition, "\n")
              else writer.finish()
              e.accepted = true
            }
          }
        }
      }
    }
  }

  // ── the tools ─────────────────────────────────────────────────────────────
  component Gap: Item {
    width: Theme.sp.md
    height: Theme.ctl.md
    Rectangle { anchors.centerIn: parent; width: Theme.line; height: Theme.sp.lg; color: Theme.controlHover }
  }
  component Tool: Button {
    property string tip: ""
    ghost: true
    onHoveredChanged: {
      if (hovered) win.hint = tip
      else if (win.hint === tip) win.hint = ""
    }
  }

  Card {
    id: bar
    anchors.horizontalCenter: parent.horizontalCenter
    y: Theme.sp.lg - Theme.rise * (1 - win.reveal.progress)
    width: row.implicitWidth + 2 * Theme.sp.sm
    height: Theme.ctl.md + 2 * Theme.sp.sm
    opacity: win.reveal.progress

    Row {
      id: row
      anchors.centerIn: parent
      spacing: Theme.sp.xs

      Repeater {
        model: win.tools
        Tool {
          required property var modelData
          icon: modelData.icon
          tip: modelData.name + "  " + modelData.key
          on: Shot.tool === modelData.id
          onClicked: win.setTool(modelData.id)
        }
      }

      Gap {}

      Repeater {
        model: win.inks
        Item {
          id: swatch
          required property var modelData
          required property int index
          readonly property bool chosen: Shot.ink === index
          width: Theme.ctl.sm
          height: Theme.ctl.md
          Rectangle {
            anchors.centerIn: parent
            width: swatch.chosen ? Theme.sp.xl : over.containsMouse ? 20 : Theme.sp.lg
            height: width
            color: swatch.modelData.color
            // black needs an edge to show on the toolbar
            readonly property bool dark: Qt.colorEqual(color, Theme.bg0h)
            border.width: swatch.chosen ? Theme.line : dark ? 1 : 0
            border.color: dark ? Theme.textMid : Theme.bg0h
            Behavior on width { Anim { kind: "hover" } }
          }
          MouseArea {
            id: over
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            readonly property string tip: swatch.modelData.name + "  " + (swatch.index + 1)
            onContainsMouseChanged: {
              if (containsMouse) win.hint = tip
              else if (win.hint === tip) win.hint = ""
            }
            onClicked: Shot.ink = swatch.index
          }
        }
      }

      Gap {}

      Repeater {
        model: ["Small", "Medium", "Large"]
        Tool {
          id: sizer
          required property string modelData
          required property int index
          tip: modelData + "  [ ] or the wheel"
          on: Shot.inkSize === index
          onClicked: win.setSize(index)
          Rectangle {
            anchors.centerIn: parent
            width: [4, 8, 14][sizer.index]
            height: width
            radius: width / 2
            color: sizer.on ? Theme.accent : Theme.textMid
          }
        }
      }

      Gap {}

      Tool { icon: "\u{f054c}"; tip: "Undo  Ctrl Z"; enabled: win.past.length > 0; onClicked: win.undo() }
      Tool { icon: "\u{f044e}"; tip: "Redo  Ctrl Shift Z"; enabled: win.future.length > 0; onClicked: win.redo() }

      Gap {}

      Tool { icon: "\u{f0156}"; tip: "Leave  Esc"; danger: true; onClicked: win.leave() }
      Tool {
        icon: "\u{f012c}"
        text: win.saving ? "Saving" : "Done"
        tip: "Copy & save  Enter"
        on: true
        ghost: false
        onClicked: win.done()
      }
    }
  }

  // what the button under the pointer is, or what the tool in hand can do
  Card {
    id: tips
    anchors.horizontalCenter: parent.horizontalCenter
    y: win.height - Theme.sp.lg - height + Theme.rise * (1 - win.reveal.progress)
    width: tip.implicitWidth + 2 * Theme.sp.md
    height: Theme.ctl.sm + Theme.sp.xs
    opacity: win.reveal.progress

    Label {
      id: tip
      anchors.centerIn: parent
      font.pixelSize: Theme.textSm
      color: win.sure ? Theme.warn : win.hint !== "" ? Theme.textHi : Theme.textMid
      text: win.sure ? "Esc again throws the drawing away"
          : win.hint !== "" ? win.hint
          : writer.active ? "Enter  place it     Shift Enter  new line     Esc  cancel"
          : Shot.tool === "move" ? "Drag a mark to move it     Del  delete it     Enter  done"
          : Shot.tool === "text" ? "Click where the text goes     Enter  done     Esc  leave"
          : Shot.tool === "step" ? "Click to put the next number     Enter  done     Esc  leave"
          : (Shot.tool === "blur" || Shot.tool === "box" ? "Shift  square" : "Shift  straight")
            + "     Right-click  delete a mark     Enter  done     Esc  leave"
    }
  }
}
